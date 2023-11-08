pragma solidity 0.8.19;

import {SafeMath} from "@openzeppelin/contracts/utils/math/SafeMath.sol";

/**
 * @title StakeManagerStakingData
 * @notice Holds all staking related data.
 * Note that this is contract is designed to be included in StakeManager. It is upgradeable.
 */
abstract contract StakeManagerStakingData {
    using SafeMath for uint256;

    // slither-disable-next-line naming-convention
    // uint256 internal _totalStake;
    // validator => child chain id => stake amount
    mapping(address => mapping(uint256 => uint256)) private _stakes;
    // validator => child chain id => delegation amount
    mapping(address => mapping(uint256 => uint256)) private _delegations;
    // child chain id => total stake
    mapping(uint256 => uint256) private _totalStakePerChild;
    // // validator address => stake across all child chains.
    // mapping(address => uint256) private _totalStakes;
    // // validator address => withdrawable stake.
    // mapping(address => uint256) private _withdrawableStakes;
    // validator address => child chain id => withdrawable stake.
    mapping(address => mapping(uint256 => uint256)) private _withdrawableStakes;
    // validator address => child chain id => withdrawable delegation.
    mapping(address => mapping(uint256 => uint256)) private _withdrawableDelegations;

    function _addStake(address validator, uint256 id, uint256 amount) internal {
        _stakes[validator][id] = _stakes[validator][id].add(amount);
        _totalStakePerChild[id] = _totalStakePerChild[id].add(amount);
        // _totalStakes[validator] += amount;
        // _totalStake += amount;
    }

    function _removeStake(address validator, uint256 id, uint256 amount) internal {
        _stakes[validator][id] =
            _stakes[validator][id].sub(amount, "remove stake amount exceeds validator stake amount");
        _totalStakePerChild[id] = _totalStakePerChild[id].sub(amount, "remove stake amount exceeds total stake amount");
        // _totalStakes[validator] -= amount;
        // _totalStake -= amount;
        _withdrawableStakes[validator][id] = _withdrawableStakes[validator][id].add(amount);
    }

    function _addDelegation(address validator, uint256 id, uint256 amount) internal {
        _delegations[validator][id] = _delegations[validator][id].add(amount);
        _totalStakePerChild[id] = _totalStakePerChild[id].add(amount);
    }

    function _removeDelegation(address validator, uint256 id, uint256 amount) internal {
        _delegations[validator][id] =
            _delegations[validator][id].sub(amount, "remove delegation amount exceeds validator delegation amount");
        _totalStakePerChild[id] =
            _totalStakePerChild[id].sub(amount, "remove delegation amount exceeds total stake amount");
        _withdrawableDelegations[validator][id] = _withdrawableDelegations[validator][id].add(amount);
    }
    }

    function _withdrawStake(address validator, uint256 id, uint256 amount) internal {
        _withdrawableStakes[validator][id] =
            _withdrawableStakes[validator][id].sub(amount, "remove withdrawable stake amount exceeds total amount");
    }

    function _withdrawableStakeOf(address validator, uint256 id) internal view returns (uint256 amount) {
        amount = _withdrawableStakes[validator][id];
    }

    function _withdrawDelegation(address validator, uint256 id, uint256 amount) internal {
        _withdrawableDelegations[validator][id] = _withdrawableDelegations[validator][id].sub(
            amount, "remove withdrawable delegation amount exceeds total amount"
        );
    }

    function _withdrawableDelegationOf(address validator, uint256 id) internal view returns (uint256 amount) {
        amount = _withdrawableDelegations[validator][id];
    }

    function _totalStakeOfChild(uint256 id) internal view returns (uint256 amount) {
        amount = _totalStakePerChild[id];
    }

    function _stakeOf(address validator, uint256 id) internal view returns (uint256 amount) {
        amount = _stakes[validator][id];
    }

    function _delegationOf(address validator, uint256 id) internal view returns (uint256 amount) {
        amount = _delegations[validator][id];
    }

    // function _totalStakeOf(address validator) internal view returns (uint256 amount) {
    //     amount = _totalStakes[validator];
    // }

    // Storage gap
    // slither-disable-next-line unused-state,naming-convention

    uint256[50] private __gap;
}
