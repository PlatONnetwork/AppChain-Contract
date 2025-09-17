// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts/utils/Context.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "../../interfaces/rootchain/registry/IRegistryManager.sol";
import "../../interfaces/rootchain/staking/ICustomChildChainManager.sol";
import "../../interfaces/rootchain/staking/IChildChainManager.sol";
import "../../interfaces/rootchain/staking/IStakeManager.sol";
import "../registry/RegistryManager.sol";
import "../../lib/UtilLib.sol";
import "./StakeManagerStakingData.sol";

contract StakeManager is Context, IStakeManager, Initializable, StakeManagerStakingData {
    using SafeERC20 for IERC20;
    using UtilLib for bytes;

    IRegistryManager public registryManager;
    uint256 public minStake;
    uint256 public minDelegate;

    modifier onlyChildChainManager() {
        uint256 id = registryManager.idFor(address(this));
        require(_msgSender() == registryManager.getChildChainManager(id), "StakeManager: ONLY_CHILD_CHAIN_MANAGER");
        _;
    }

    constructor() {
        _disableInitializers(); // To prevent the implementation contract from being used.
    }

    function initialize(address _registryManager, uint256 _minStake, uint256 _minDelegate) public initializer {
        registryManager = IRegistryManager(_registryManager);
        minStake = _minStake;
        minDelegate = _minDelegate;
    }

    /**
     * @inheritdoc IStakeManager
     */
    function stakeFor(ValidatorStake calldata stake) external {
        require(_msgSender() == stake.owner,  "StakeManager: INVALID_STAKE_OWNER");
        require(stake.stakeAmount >= minStake, "StakeManager: INVALID_STAKE_AMOUNT");
        require(
            0 <= stake.commissionRate && stake.commissionRate <= MAX_COMMISION_RATE,
            "StakeManager: INVALID_COMMISSION_RATE"
        );
        require(stake.pubKey.length == 64, "StakeManager: INVALIDA_ECDSA_PUBKEY");
        require(stake.blsKey.length == 48, "StakeManager: INVALIDA_BLS_PUBKEY");

        uint256 id = registryManager.idFor(address(this));
        IERC20(registryManager.tokenOf(id)).safeTransferFrom(_msgSender(), address(this), stake.stakeAmount);
        address validator = (stake.pubKey)._getSignerFromPubKey();
        _addStake(validator, stake.stakeAmount);
        IChildChainManager manager = IChildChainManager(registryManager.getChildChainManager(id));
        manager.onStake(validator, stake.owner, stake.stakeAmount, stake.commissionRate, stake.pubKey, stake.blsKey);
        emit StakeAdded(validator, stake.stakeAmount);
    }

    function addStake(address validator, uint256 amount) external {
        require(_stakeOf(validator) > 0, "StakeManager: INVALID_VALIDATOR");
        uint256 id = registryManager.idFor(address(this));
        IERC20(registryManager.tokenOf(id)).safeTransferFrom(_msgSender(), address(this), amount);
        _addStake(validator, amount);
        IChildChainManager manager = IChildChainManager(registryManager.getChildChainManager(id));
        manager.onAddStake(validator, amount);
        emit StakeAdded(validator, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function releaseStakeOf(address validator, uint256 amount) external onlyChildChainManager {
        _removeStake(validator, amount);
        // slither-disable-next-line reentrancy-events
        emit StakeRemoved(validator, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function delegateFor(address validator, address delegator, uint256 amount) external {
        require(amount >= minDelegate, "StakeManager: INVALID_DELEGATE_AMOUNT");
        uint256 id = registryManager.idFor(address(this));
        IERC20(registryManager.tokenOf(id)).safeTransferFrom(_msgSender(), address(this), amount);
        _addDelegation(validator, _msgSender(), amount);
        IChildChainManager manager = IChildChainManager(registryManager.getChildChainManager(id));
        manager.onDelegate(validator, delegator, amount);
        emit DelegationAdded(validator, delegator, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function releaseDelegationOf(address validator, address delegator, uint256 amount) external onlyChildChainManager {
        _removeDelegation(validator, delegator, amount);
        // slither-disable-next-line reentrancy-events
        emit DelegationRemoved(validator, delegator, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function withdrawStake(address validator, address to, uint256 amount) external {
        _withdrawStake(validator, _msgSender(), to, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function withdrawDelegation(address validator, address to, uint256 amount) external {
        _withdrawDelegation(validator, _msgSender(), to, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function slashStakeOf(address validator, uint256 amount) external onlyChildChainManager {
        uint256 stake = _stakeOf(validator);
        if (amount > stake) amount = stake;
        _removeStake(validator, stake);
        uint256 id = registryManager.idFor(address(this));
        ICustomChildChainManager manager = ICustomChildChainManager(registryManager.getChildChainManager(id));
        _withdrawStake(validator, manager.getValidator(validator).owner, _msgSender(), amount);
        emit StakeRemoved(validator, stake);
        emit ValidatorStakeSlashed(validator, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function withdrawableStake(address validator) external view returns (uint256 amount) {
        amount = _withdrawableStakeOf(validator);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function withdrawableDelegation(address validator) external view returns (uint256 amount) {
        amount = _withdrawableDelegationOf(validator, _msgSender());
    }

    /**
     * @inheritdoc IStakeManager
     */
    function totalStake() external view returns (uint256 amount) {
        amount = _totalStake;
    }

    /**
     * @inheritdoc IStakeManager
     */
    function totalDelegation() external view returns (uint256 amount) {
        amount = _totalDelegation;
    }

    /**
     * @inheritdoc IStakeManager
     */
    function stakeOf(address validator) public view returns (uint256 amount) {
        amount = _stakeOf(validator);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function delegationOf(address validator) external view returns (uint256 amount) {
        amount = _delegationOf(validator, _msgSender());
    }

    /**
     * @inheritdoc IStakeManager
     */
    function validatorDelegationOf(address validator) external view returns (uint256 amount) {
        amount = _validatorDelegationOf(validator);
    }

    function _withdrawStake(address validator, address owner, address to, uint256 amount) private {
        uint256 id = registryManager.idFor(address(this));
        ICustomChildChainManager manager = ICustomChildChainManager(registryManager.getChildChainManager(id));
        require(manager.getValidator(validator).owner == owner, "StakeManager: INVALID_STAKE_OWNER");
        _withdrawStake(validator, amount);
        // slither-disable-next-line reentrancy-events
        IERC20(registryManager.tokenOf(id)).safeTransfer(to, amount);
        emit StakeWithdrawn(validator, to, amount);
    }

    /* onlyDelegation */
    function _withdrawDelegation(address validator, address delegator, address to, uint256 amount) private {
        _withdrawDelegation(validator, delegator, amount);
        // slither-disable-next-line reentrancy-events
        uint256 id = registryManager.idFor(address(this));
        IERC20(registryManager.tokenOf(id)).safeTransfer(to, amount);
        emit DelegationWithdrawn(validator, to, amount);
    }

    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
