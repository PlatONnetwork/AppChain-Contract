// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import "@openzeppelin-upgradeable/contracts/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "./ChildChainManager.sol";
import "../../interfaces/common/IStateSender.sol";
import "../../interfaces/rootchain/staking/ICustomChildChainManager.sol";
import "../../interfaces/rootchain/IExitHelper.sol";
import "../../lib/GenesisLib.sol";

contract CustomChildChainManager is Initializable, OwnableUpgradeable, ICustomChildChainManager, ChildChainManager {
    using SafeERC20 for IERC20;
    using GenesisLib for GenesisSet;

    bytes32 private constant _STAKE_SIG = keccak256("STAKE");
    bytes32 private constant _ADDSTAKE_SIG = keccak256("ADDSTAKE");
    bytes32 private constant _UNSTAKE_SIG = keccak256("UNSTAKE");
    bytes32 private constant _SLASH_SIG = keccak256("SLASH");
    bytes32 private constant _DELEGATE_SIG = keccak256("DELEGATE");
    bytes32 private constant _UNDELEGATE_SIG = keccak256("UNDELEGATE");

    IStateSender private _stateSender;
    IERC20 private _token;
    address private _childStakeHandler; // StakeHandler address on ChildChain
    address private _exitHelper;

    GenesisSet private _genesis;

    mapping(address => Validator) public validators;

    modifier onlyValidator(address validator) {
        if (!validators[validator].isActive) revert Unauthorized("DEACTIVATED VALIDATOR");
        _;
    }

    constructor() {
        _disableInitializers(); // To prevent the implementation contract from being used.
    }

    function initialize(
        address newOwner,
        address newStakeManager,
        address newStateSender,
        address newToken,
        address newChildStakeHandler,
        address newExitHelper
    ) public initializer {
        require(
            newOwner != address(0) && newStakeManager != address(0) && newStateSender != address(0)
                && newToken != address(0) && newChildStakeHandler != address(0) && newExitHelper != address(0),
            "CustomChildChainManager: INVALID_INITIALIZE_INPUT"
        );
        __ChildChainManager_init(newStakeManager);
        _stateSender = IStateSender(newStateSender);
        _token = IERC20(newToken);
        _childStakeHandler = newChildStakeHandler;
        _exitHelper = newExitHelper;
        _transferOwnership(newOwner);
    }

    /**
     * @inheritdoc ICustomChildChainManager
     */
    function finalizeGenesis() external onlyOwner {
        // calling the library directly once fixes the coverage issue
        // https://github.com/foundry-rs/foundry/issues/4854#issuecomment-1528897219
        GenesisLib.finalize(_genesis);
        emit GenesisFinalized(_genesis.set().length);
    }

    /**
     * @inheritdoc ICustomChildChainManager
     */
    function enableStaking() external onlyOwner {
        _genesis.enableStaking();
        emit StakingEnabled();
    }

    /**
     * @inheritdoc ICustomChildChainManager
     */
    function withdrawSlashedStake(address to) external onlyOwner {
        uint256 balance = _token.balanceOf(address(this));
        _token.safeTransfer(to, balance);
    }

    function onL2StateReceive(uint256 id, address sender, bytes calldata data) external {
        require(msg.sender == _exitHelper, "CustomChildChainManager: ONLY_EXIT_HELPER");
        require(sender == _childStakeHandler, "CustomChildChainManager: ONLY_CHILD_STAKE_HANDLER");

        if (bytes32(data[:32]) == _UNSTAKE_SIG) {
            (, address validator, uint256 amount) = abi.decode(data, (bytes32, address, uint256));
            _unstake(validator, amount);
        } else if (bytes32(data[:32]) == _SLASH_SIG) {
            (, address[] memory validatorsToSlash, uint256 slashingPercentage, uint256 slashIncentivePercentage) =
                abi.decode(data, (bytes32, address[], uint256, uint256));
            _slash(id, validatorsToSlash, slashingPercentage, slashIncentivePercentage);
        } else if (bytes32(data[:32]) == _UNDELEGATE_SIG) {
            (, address validator, address delegator, uint256 amount) =
                abi.decode(data, (bytes32, address, address, uint256));
            _undelegation(validator, delegator, amount);
        } else {
            revert("CustomChildChainManager: INVALID_METHOD_SIGNATURE");
        }
    }

    /**
     * @inheritdoc ICustomChildChainManager
     */
    function genesisSet() external view returns (GenesisValidator[] memory) {
        return _genesis.set();
    }

    /**
     *
     * @inheritdoc ICustomChildChainManager
     */
    function getValidator(address _validator) external view returns (Validator memory) {
        return validators[_validator];
    }

    function _onStake(
        address validator,
        address owner,
        uint256 amount,
        uint256 commissionRate,
        bytes calldata pubKey,
        bytes calldata blsKey
    ) internal override {
        if (_genesis.gatheringGenesisValidators()) {
            _register(validator, owner, pubKey, blsKey);
            _genesis.insert(validator, owner, amount);
        } else if (_genesis.completed()) {
            _register(validator, owner, pubKey, blsKey);
            _stateSender.syncState(
                _childStakeHandler, abi.encode(_STAKE_SIG, validator, owner, amount, commissionRate, blsKey, pubKey)
            );
        } else {
            revert Unauthorized("Wait for genesis");
        }
    }

    function _onAddStake(address validator, uint256 amount) internal override onlyValidator(validator) {
        if (_genesis.completed()) {
            _stateSender.syncState(_childStakeHandler, abi.encode(_ADDSTAKE_SIG, validator, amount));
        } else {
            revert Unauthorized("Wait for genesis");
        }
    }

    function _onDelegate(address validator, address delegator, uint256 amount)
        internal
        override
        onlyValidator(validator)
    {
        if (_genesis.completed()) {
            _stateSender.syncState(_childStakeHandler, abi.encode(_DELEGATE_SIG, validator, delegator, amount));
        } else {
            revert Unauthorized("Wait for genesis");
        }
    }

    function _unstake(address validator, uint256 amount) internal {
        // slither-disable-next-line reentrancy-benign,reentrancy-events
        _stakeManager.releaseStakeOf(validator, amount);
        _removeIfValidatorUnstaked(validator);
    }

    function _undelegation(address validator, address delegator, uint256 amount) internal {
        _stakeManager.releaseDelegationOf(validator, delegator, amount);
    }

    function _slash(
        uint256 childChainEventId,
        address[] memory validatorsToSlash,
        uint256 slashingPercentage,
        uint256 slashIncentivePercentage
    ) internal {
        uint256 length = validatorsToSlash.length;
        uint256 totalSlashedAmount;

        uint256[] memory amountsToSlash = new uint256[](length);

        for (uint256 i = 0; i < length;) {
            uint256 slashedAmount = (_stakeManager.stakeOf(validatorsToSlash[i]) * slashingPercentage) / 100;
            // slither-disable-next-line reentrancy-benign,reentrancy-events,reentrancy-no-eth
            _stakeManager.slashStakeOf(validatorsToSlash[i], slashedAmount);
            _removeIfValidatorUnstaked(validatorsToSlash[i]);
            totalSlashedAmount += slashedAmount;
            amountsToSlash[i] = slashedAmount;
            unchecked {
                ++i;
            }
        }

        // contract will always have enough balance since slashStakeOf returns entire slashed amount
        uint256 rewardAmount = (totalSlashedAmount * slashIncentivePercentage) / 100;
        _token.safeTransfer(IExitHelper(_exitHelper).caller(), rewardAmount);

        // complete slashing on child chain
        _stateSender.syncState(
            _childStakeHandler, abi.encode(_SLASH_SIG, childChainEventId, validatorsToSlash, amountsToSlash)
        );
    }

    function _removeIfValidatorUnstaked(address validator) internal {
        if (_stakeManager.stakeOf(validator) == 0) {
            validators[validator].isActive = false;
            emit ValidatorDeactivated(validator);
        }
    }

    function _register(address _validator, address owner, bytes memory pubKey, bytes memory blsKey) internal {
        Validator storage validator = validators[_validator];
        if (validator.isActive) revert Unauthorized("VALIDATOR ALREADY ACTIVATED");
        validator.owner = owner;
        validator.pubKey = pubKey;
        validator.blsKey = blsKey;
        validator.isActive = true;
        emit ValidatorRegistered(_validator, owner, pubKey, blsKey);
    }

    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
