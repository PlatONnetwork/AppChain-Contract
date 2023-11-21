// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "../../../interfaces/rootchain/staking/IChildChainManager.sol";

struct ValidatorStake {
    address owner;
    uint256 stakeAmount;
    uint256 commissionRate;
    bytes pubKey; // ecdsa keySize: 64 bytes --- uint256[2] pubKey(x,y)
    uint256[2] blsKey; // bls keySize: 48 bytes   --- uint256[2] blsKey(x,y)
}

/**
 * @title IStakeManager
 *     @notice Manages stakes for all child chains
 */
interface IStakeManager {
    event StakeAdded(address indexed validator, uint256 amount);
    event StakeRemoved(address indexed validator, uint256 amount);
    event StakeWithdrawn(address indexed validator, address indexed recipient, uint256 amount);
    event DelegationAdded(address indexed validator, address indexed delegater, uint256 amount);
    event DelegationRemoved(address indexed validator, address indexed delegater, uint256 amount);
    event DelegationWithdrawn(address indexed validator, address indexed recipient, uint256 amount);
    event ValidatorStakeSlashed(address indexed validator, uint256 amount);

    /// @notice called by a validator to stake for a child chain
    function stakeFor(ValidatorStake calldata stake) external;

    function addSake(address validator, uint256 amount) external;

    /// @notice called by child manager contract to release a validator's stake
    function releaseStakeOf(address validator, uint256 amount) external;

    function delegateFor(address validator, address delegater, uint256 amount) external;

    function releaseDelegationOf(address validator, address delegater, uint256 amount) external;

    /// @notice allows a validator to withdraw released stake
    function withdrawStake(address validator, address to, uint256 amount) external;
    function withdrawDelegation(address validator, address to, uint256 amount) external;

    /// @notice called by child manager contract to slash a validator's stake
    /// @notice manager collects slashed amount
    function slashStakeOf(address validator, uint256 amount) external;

    /// @notice returns the amount of stake a validator can withdraw
    function withdrawableStake(address validator) external view returns (uint256 amount);

    function withdrawableDelegation(address validator) external view returns (uint256 amount);

    /// @notice returns the total amount staked for all child chains
    function totalStake() external view returns (uint256 amount);

    /// @notice returns the total amount delegation for all child chains
    function totalDelegation() external view returns (uint256 amount);

    /// @notice returns the amount staked by a validator for a child chain
    function stakeOf(address validator) external view returns (uint256 amount);

    /// @notice returns the amount delegation of msg.sender by a validator for a child chain
    function delegationOf(address validator) external view returns (uint256 amount);

    /// @notice returns the total amount delegation by a validator for a child chain
    function validatorDelegationOf(address validator) external view returns (uint256 amount);
}
