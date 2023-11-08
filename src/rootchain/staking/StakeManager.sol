// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {Initializable} from "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IStakeManager} from "../../interfaces/rootchain/staking/IStakeManager.sol";
import {ValidatorStake} from "../../interfaces/rootchain/staking/IStakeManager.sol";
// import {StakeManagerChildData} from "./StakeManagerChildData.sol";
import {StakeManagerStakingData} from "./StakeManagerStakingData.sol";
import {IRegistryManager} from "../../interfaces/rootchain/registry/IRegistryManager.sol";
import {RegistryManager} from "../registry/RegistryManager.sol";
import {ValidatorShareFactory} from "./ValidatorShareFactory.sol";
import {ValidatorShareFactory} from "./ValidatorShareFactory.sol";
import {UtilLib} from "../../lib/UtilLib.sol";

contract StakeManager is IStakeManager, Initializable, StakeManagerStakingData {
    using SafeERC20 for IERC20;
    using UtilLib for bytes;

    address public registryManager;
    address public validatorShareLogic;
    ValidatorShareFactory public validatorShareFactory;

    function initialize(address _registryManager, address _validatorShare, address _validatorShareFactory)
        public
        initializer
    {
        registryManager = _registryManager;
        validatorShareLogic = _validatorShare;
        validatorShareFactory = _validatorShareFactory;
    }

    /**
     * @inheritdoc IStakeManager
     */
    function stakeFor(ValidatorStake calldata stake, string calldata desc) external {
        require(id != 0 && id <= _counter, "StakeManager: INVALID_ID");
        // slither-disable-next-line reentrancy-benign,reentrancy-events
        IRegistryManager(registryManager).tokenOf(id).safeTransferFrom(msg.sender, address(this), amount);
        address validator = (stake.signerKey)._getSignerFromPubKey();
        _addStake(validator, id, amount);
        IChildChainManager manager = managerOf(id);
        manager.onStake(msg.sender, amount);
        // slither-disable-next-line reentrancy-events
        emit StakeAdded(id, validator, msg.sender, amount);
    }

    // @todo delegation()

    /**
     * @inheritdoc IStakeManager
     */
    function releaseStakeOf(address validator, uint256 amount) external {
        uint256 id = idFor(msg.sender); // only CustomChildChainManager call
        _removeStake(validator, id, amount);
        // slither-disable-next-line reentrancy-events
        emit StakeRemoved(id, validator, msg.sender, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function releaseDelegationOf(address validator, uint256 amount) external {
        uint256 id = idFor(msg.sender); // only CustomChildChainManager call
        _removeDelegation(validator, id, amount);
        // slither-disable-next-line reentrancy-events
        emit DelegationRemoved(id, validator, msg.sender, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function withdrawStake(address validator, address to, uint256 id, uint256 amount) external {
        _withdrawStake(validator, to, id, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function withdrawDelegation(address validator, address to, uint256 id, uint256 amount) external {
        _withdrawDelegation(validator, to, id, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function slashStakeOf(address validator, uint256 amount) external {
        uint256 id = idFor(msg.sender); // only CustomChildChainManager call
        uint256 stake = _stakeOf(validator, id);
        if (amount > stake) amount = stake;
        _removeStake(validator, id, stake);
        _withdrawStake(validator, msg.sender, id, amount);
        emit StakeRemoved(id, validator, stake);
        emit ValidatorStakeSlashed(id, validator, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function slashDelegationOf(address validator, uint256 amount) external {
        uint256 id = idFor(msg.sender); // only CustomChildChainManager call
        uint256 delegation = _delegationOf(validator, id);
        if (amount > delegation) amount = delegation;
        _removeDelegation(validator, id, delegation);
        _withdrawDelegation(validator, msg.sender, id, amount);
        emit DelegationRemoved(id, validator, stake);
        emit ValidatorDelegationSlashed(id, validator, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function withdrawableStake(address validator, uint256 id) external view returns (uint256 amount) {
        amount = _withdrawableStakeOf(validator, id);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function withdrawableDelegation(address validator, uint256 id) external view returns (uint256 amount) {
        amount = _withdrawableDelegationOf(validator);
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
    function totalStakeOfChild(uint256 id) external view returns (uint256 amount) {
        amount = _totalStakeOfChild(id);
    }

    // /**
    //  * @inheritdoc IStakeManager
    //  */
    // function totalStakeOf(address validator) external view returns (uint256 amount) {
    //     amount = _totalStakeOf(validator);
    // }

    /**
     * @inheritdoc IStakeManager
     */
    function stakeOf(address validator, uint256 id) public view returns (uint256 amount) {
        amount = _stakeOf(validator, id);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function managerOf(uint256 id) public view returns (IChildChainManager manager) {
        manager = IChildChainManager(_managerOf(id));
    }

    /**
     * @inheritdoc IStakeManager
     */
    function idFor(address manager) public view returns (uint256 id) {
        id = _idFor(manager);
    }

    function _withdrawStake(address validator, address to, uint256 id, uint256 amount) private {
        _withdrawStake(validator, id, amount);
        // slither-disable-next-line reentrancy-events
        IRegistryManager(registryManager).tokenOf(id).safeTransfer(to, amount);
        emit StakeWithdrawn(validator, to, amount);
    }

    /* onlyDelegation */
    function _withdrawDelegation(address validator, address to, uint256 id, uint256 amount) private {
        _withdrawDelegation(validator, id, amount);
        // slither-disable-next-line reentrancy-events
        IRegistryManager(registryManager).tokenOf(id).safeTransfer(to, amount);
        emit DelegationWithdrawn(validator, to, amount);
    }

    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
