pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/math/SafeMath.sol";

/**
 * @title StakeManagerStakingData
 * @notice Holds all staking related data.
 * Note that this is contract is designed to be included in StakeManager. It is upgradeable.
 */
abstract contract StakeManagerStakingData {
    using SafeMath for uint256;

    uint256 constant MAX_COMMISION_RATE = 100; // 100%

    uint256 internal _totalStake;
    uint256 internal _totalDelegation;
    // validator  => stake amount
    mapping(address => uint256) private _stakes;
    // validator  => delegation amount
    mapping(address => uint256) private _validatorDelegations;
    // validator  => delegater => delegation amount
    mapping(address => mapping(address => uint256)) private _delegations;
    // validator address => withdrawable stake.
    mapping(address => uint256) private _withdrawableStakes;
    // validator address => withdrawable delegation.
    mapping(address => uint256) private _withdrawableValidatorDelegations;
    // validator address => delegater => withdrawable delegation
    mapping(address => mapping(address => uint256)) private _withdrawableDelegations;

    // @todo maybe add rewards things

    function _addStake(address validator, uint256 amount) internal {
        _stakes[validator] = _stakes[validator].add(amount);
        _totalStake = _totalStake.add(amount);
    }

    function _removeStake(address validator, uint256 amount) internal {
        _stakes[validator] = _stakes[validator].sub(amount, "remove stake amount exceeds validator stake amount");
        _totalStake = _totalStake.sub(amount, "remove stake amount exceeds total stake amount");
        _withdrawableStakes[validator] = _withdrawableStakes[validator].add(amount);
    }

    function _addDelegation(address validator, address delegater, uint256 amount) internal {
        _validatorDelegations[validator] = _validatorDelegations[validator].add(amount);
        _delegations[validator][delegater] = _delegations[validator][delegater].add(amount);
        _totalDelegation = _totalDelegation.add(amount);
    }

    function _removeDelegation(address validator, address delegater, uint256 amount) internal {
        _validatorDelegations[validator] =
            _validatorDelegations[validator].sub(amount, "remove delegation amount exceeds validator delegation amount");
        _delegations[validator][delegater] = _delegations[validator][delegater].sub(
            amount, "remove delegation amount of delegater exceeds delegater delegation amount"
        );
        _totalDelegation = _totalDelegation.sub(amount, "remove delegation amount exceeds total delegation amount");
        _withdrawableValidatorDelegations[validator] = _withdrawableValidatorDelegations[validator].add(amount);
        _withdrawableDelegations[validator][delegater] = _withdrawableDelegations[validator][delegater].add(amount);
    }

    function _withdrawStake(address validator, uint256 amount) internal {
        _withdrawableStakes[validator] =
            _withdrawableStakes[validator].sub(amount, "remove withdrawable stake amount exceeds total amount");
    }

    function _withdrawableStakeOf(address validator) internal view returns (uint256 amount) {
        amount = _withdrawableStakes[validator];
    }

    function _withdrawDelegation(address validator, address delegater, uint256 amount) internal {
        _withdrawableValidatorDelegations[validator] = _withdrawableValidatorDelegations[validator].sub(
            amount, "remove withdrawable delegation amount exceeds total amount of validator withdraw delegation"
        );
        _withdrawableDelegations[validator][delegater] = _withdrawableDelegations[validator][delegater].sub(
            amount, "remove withdrawable delegation amount exceeds total amount of delegater withdraw delegation"
        );
    }

    function _withdrawableValidatorDelegationOf(address validator) internal view returns (uint256 amount) {
        amount = _withdrawableValidatorDelegations[validator];
    }

    function _withdrawableDelegationOf(address validator, address delegater) internal view returns (uint256 amount) {
        amount = _withdrawableDelegations[validator][delegater];
    }

    function _stakeOf(address validator) internal view returns (uint256 amount) {
        amount = _stakes[validator];
    }

    function _validatorDelegationOf(address validator) internal view returns (uint256 amount) {
        amount = _validatorDelegations[validator];
    }

    function _delegationOf(address validator, address delegater) internal view returns (uint256 amount) {
        amount = _delegations[validator][delegater];
    }

    // Storage gap
    // slither-disable-next-line unused-state,naming-convention

    uint256[50] private __gap;
}
