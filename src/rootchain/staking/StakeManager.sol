// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {Initializable} from "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {IStakeManager} from "../../interfaces/rootchain/staking/IStakeManager.sol";
import {StakeManagerChildData} from "./StakeManagerChildData.sol";
import {StakeManagerStakingData} from "./StakeManagerStakingData.sol";
import {ValidatorShareFactory} from "./ValidatorShareFactory.sol";
import {UtilLib} from "../../lib/UtilLib.sol";

contract StakeManager is IStakeManager, Initializable, StakeManagerChildData, StakeManagerStakingData {
    using SafeERC20 for IERC20;

    IERC20 public _stakingToken;
    address public _validatorShareLogic;
    ValidatorShareFactory public validatorShareFactory;

    function initialize(address newStakingToken) public initializer {
        _stakingToken = IERC20(newStakingToken);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function registerChildChain(address manager, address stakingToken) external returns (uint256 id) {
        require(_ids[manager] == 0, "StakeManager: CHILD_CHAIN_MANAGER_ALREADY_SET");
        require(!_tokenize[stakingToken], "StakeManager: TOKEN_ALREADY_SET");
        id = _registerChild(manager, stakingToken);
        IChildChainManager(manager).onInit(id);
        // slither-disable-next-line reentrancy-events
        emit ChildChainManagerRegistered(id, manager);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function stakeFor(uint256 id, ValidatorStake calldata stake, string calldata desc) external {
        require(id != 0 && id <= _counter, "StakeManager: INVALID_ID");
        // slither-disable-next-line reentrancy-benign,reentrancy-events
        _tokenOf(id).safeTransferFrom(msg.sender, address(this), amount);
        address validator = UtilLib._getSignerFromPubKey(stake.signerKey);
        _addStake(validator, id, amount);
        IChildChainManager manager = managerOf(id);
        manager.onStake(msg.sender, amount);
        // slither-disable-next-line reentrancy-events
        emit StakeAdded(id, validator, msg.sender, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function releaseStakeOf(address validator, uint256 amount) external {
        uint256 id = idFor(msg.sender);
        _removeStake(validator, id, amount);
        // slither-disable-next-line reentrancy-events
        emit StakeRemoved(id, validator, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function withdrawStake(address to, uint256 amount) external {
        _withdrawStake(msg.sender, to, amount);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function slashStakeOf(address validator, uint256 amount) external {
        uint256 id = idFor(msg.sender);
        uint256 stake = _stakeOf(validator, id);
        if (amount > stake) amount = stake;
        _removeStake(validator, id, stake);
        _withdrawStake(validator, msg.sender, amount);
        emit StakeRemoved(id, validator, stake);
        emit ValidatorSlashed(id, validator, amount);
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
    function totalStake() external view returns (uint256 amount) {
        amount = _totalStake;
    }

    /**
     * @inheritdoc IStakeManager
     */
    function totalStakeOfChild(uint256 id) external view returns (uint256 amount) {
        amount = _totalStakeOfChild(id);
    }

    /**
     * @inheritdoc IStakeManager
     */
    function totalStakeOf(address validator) external view returns (uint256 amount) {
        amount = _totalStakeOf(validator);
    }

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

    function _withdrawStake(address validator, address to, uint256 amount) private {
        _withdrawStake(validator, amount);
        // slither-disable-next-line reentrancy-events
        _stakingToken.safeTransfer(to, amount);
        emit StakeWithdrawn(validator, to, amount);
    }

    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
