// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin-upgradeable/contracts/access/Ownable2StepUpgradeable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "./ChildChainManager.sol";
import "../../interfaces/common/IStateSender.sol";
import "../../interfaces/rootchain/staking/ICustomChildChainManager.sol";
import "../../interfaces/rootchain/IChildChainHelper.sol";
import "../../lib/GenesisLib.sol";

contract CustomChildChainManager is ICustomChildChainManager, Ownable2StepUpgradeable, ChildChainManager {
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
    address private _childStakeModule; // StakeModule address on ChildChain
    address private _childChainHelper;

    bytes32 public domain;

    GenesisSet private _genesis;
    mapping(address => Validator) public validators;

    // @todo maybe delete
    modifier onlyValidator(address validator) {
        if (!validators[validator].isActive) revert Unauthorized("DEACTIVATED VALIDATOR");
        _;
    }

    function initialize(
        address newStakeManager,
        address newStateSender,
        address newToken,
        address newChildStakeModule,
        address newChildChainHelper,
        string memory newDomain
    ) public initializer {
        require(
            newStakeManager != address(0) && newStateSender != address(0) && newToken != address(0)
                && newChildStakeModule != address(0) && newChildChainHelper != address(0) && bytes(newDomain).length != 0,
            "CustomChildChainManager: INVALID_INITIALIZE_INPUT"
        );
        __ChildChainManager_init(newStakeManager);
        _stateSender = IStateSender(newStateSender);
        _token = IERC20(newToken);
        _childStakeModule = newChildStakeModule;
        _childChainHelper = newChildChainHelper;
        domain = keccak256(abi.encodePacked(newDomain));
        __Ownable2Step_init();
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

    /**
     * @inheritdoc ICustomChildChainManager
     */
    function onL2StateReceive(uint256 id, address sender, bytes calldata data) external {
        if (msg.sender != _childChainHelper || sender != _childStakeModule) revert Unauthorized("_childChainHelper");
        if (bytes32(data[:32]) == _UNSTAKE_SIG) {
            (address validator, uint256 amount) = abi.decode(data[32:], (address, uint256));
            _unstake(validator, amount);
        } else if (bytes32(data[:32]) == _SLASH_SIG) {
            (address[] memory validatorsToSlash, uint256 slashingPercentage, uint256 slashIncentivePercentage) =
                abi.decode(data[32:], (address[], uint256, uint256));
            _slash(id, validatorsToSlash, slashingPercentage, slashIncentivePercentage);
        } else if (bytes32(data[:32]) == _UNDELEGATE_SIG) {
            (address validator, address delegter, uint256 amount) = abi.decode(data[32:], (address, address, uint256));
            _undelegation(validator, delegter, amount);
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
        uint256 amount,
        address benefit,
        bytes calldata pubKey,
        uint256[2] calldata blsKey
    ) internal override {
        if (_genesis.gatheringGenesisValidators()) {
            _genesis.insert(GenesisValidator(validator, benefit, amount, pubKey, blsKey));
        } else if (_genesis.completed()) {
            _register(validator, benefit, pubKey, blsKey);
            _stateSender.syncState(
                _childStakeModule, abi.encode(_STAKE_SIG, validator, amount, benefit, pubKey, blsKey)
            );
        } else {
            revert Unauthorized("Wait for genesis");
        }
    }

    function _onAddStake(address validator, uint256 amount) internal override onlyValidator(validator) {
        if (_genesis.gatheringGenesisValidators()) {
            if (_genesis.has(validator)) {
                GenesisValidator memory v = _genesis.find(validator);
                v.initialStake += amount;
                _genesis.update(v);
            } else {
                revert Unauthorized("Invalid genesis");
            }
        } else if (_genesis.completed()) {
            _stateSender.syncState(_childStakeModule, abi.encode(_ADDSTAKE_SIG, validator, amount));
        } else {
            revert Unauthorized("Wait for genesis");
        }
    }

    function _onDelegate(address validator, address delegater, uint256 amount)
        internal
        override
        onlyValidator(validator)
    {
        if (_genesis.completed()) {
            _stateSender.syncState(_childStakeModule, abi.encode(_DELEGATE_SIG, validator, delegater, amount));
        } else {
            revert Unauthorized("Wait for genesis");
        }
    }

    function _unstake(address validator, uint256 amount) internal {
        // slither-disable-next-line reentrancy-benign,reentrancy-events
        _stakeManager.releaseStakeOf(validator, amount);
        _removeIfValidatorUnstaked(validator);
    }

    function _undelegation(address validator, address delegter, uint256 amount) internal {
        _stakeManager.releaseDelegationOf(validator, delegter, amount);
    }

    function _slash(
        uint256 childChainEventId,
        address[] memory validatorsToSlash,
        uint256 slashingPercentage,
        uint256 slashIncentivePercentage
    ) internal {
        uint256 length = validatorsToSlash.length;
        uint256 totalSlashedAmount;
        for (uint256 i = 0; i < length;) {
            uint256 slashedAmount = (_stakeManager.stakeOf(validatorsToSlash[i]) * slashingPercentage) / 100;
            // slither-disable-next-line reentrancy-benign,reentrancy-events,reentrancy-no-eth
            _stakeManager.slashStakeOf(validatorsToSlash[i], slashedAmount);
            _removeIfValidatorUnstaked(validatorsToSlash[i]);
            totalSlashedAmount += slashedAmount;
            unchecked {
                ++i;
            }
        }

        // contract will always have enough balance since slashStakeOf returns entire slashed amount
        uint256 rewardAmount = (totalSlashedAmount * slashIncentivePercentage) / 100;
        _token.safeTransfer(IChildChainHelper(_childChainHelper).caller(), rewardAmount);

        // complete slashing on child chain
        _stateSender.syncState(
            _childStakeModule, abi.encode(_SLASH_SIG, childChainEventId, validatorsToSlash, slashingPercentage)
        );
    }

    function _removeIfValidatorUnstaked(address validator) internal {
        if (_stakeManager.stakeOf(validator) == 0) {
            validators[validator].isActive = false;
            emit ValidatorDeactivated(validator);
        }
    }

    function _register(address _validator, address benefit, bytes memory pubKey, uint256[2] memory blsKey) internal {
        Validator storage validator = validators[_validator];
        if (validator.isActive) revert Unauthorized("ACTIVATED VALIDATOR");
        // _verifyValidatorRegistration(msg.sender, signature, pubkey);
        validator.benefit = benefit;
        validator.pubKey = pubKey;
        validator.blsKey = blsKey;
        validator.isActive = true;
        emit ValidatorRegistered(msg.sender, benefit, pubKey, blsKey);
    }

    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
