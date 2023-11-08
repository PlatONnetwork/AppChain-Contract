// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import "../../../interfaces/rootchain/staking/IChildChainManager.sol";

struct ValidatorStake {
    address benefit;
    uint256 stake;
    bytes signerKey; // ecdsa keySize: 64 bytes
    bytes blsKey; // bls keySize: 48 bytes
}

/**
 * @title IStakeManager
 *     @notice Manages stakes for all child chains
 */
interface IStakeManager {
    event StakeAdded(uint256 indexed id, address indexed validator, address caller, uint256 amount);
    event StakeRemoved(uint256 indexed id, address indexed validator, address caller, uint256 amount);
    event StakeWithdrawn(address indexed validator, address indexed recipient, uint256 amount);
    event DelegationAdded(uint256 indexed id, address indexed validator, address caller, uint256 amount);
    event DelegationRemoved(uint256 indexed id, address indexed validator, address caller, uint256 amount);
    event DelegationWithdrawn(address indexed validator, address indexed recipient, uint256 amount);
    event ValidatorStakeSlashed(uint256 indexed id, address indexed validator, uint256 amount);
    event ValidatorDelegationSlashed(uint256 indexed id, address indexed validator, uint256 amount);

    /// @notice called by a validator to stake for a child chain
    function stakeFor(uint256 id, ValidatorStake calldata stake, string calldata desc) external;

    function addSake(uint256 id, address validatorId, uint256 amount) external;

    function subSake(uint256 id, address validatorId, uint256 amount) external;

    /// @notice called by child manager contract to release a validator's stake
    function releaseStakeOf(address validator, uint256 amount) external;
    function releaseDelegationOf(address validator, uint256 amount) external;

    /// @notice allows a validator to withdraw released stake
    function withdrawStake(address validator, address to, uint256 id, uint256 amount) external;
    function withdrawDelegation(address validator, address to, uint256 id, uint256 amount) external;

    /// @notice called by child manager contract to slash a validator's stake
    /// @notice manager collects slashed amount
    function slashStakeOf(address validator, uint256 amount) external;

    function slashDelegationOf(address validator, uint256 amount) external;

    /// @notice returns the amount of stake a validator can withdraw
    function withdrawableStake(address validator, uint256 id) external view returns (uint256 amount);

    function withdrawableDelegation(address validator, uint256 id) external view returns (uint256 amount);

    /// @notice returns the total amount staked for all child chains
    function totalStake() external view returns (uint256 amount);

    /// @notice returns the total amount staked for a child chain
    function totalStakeOfChild(uint256 id) external view returns (uint256 amount);

    // /// @notice returns the total amount staked of a validator for all child chains
    // function totalStakeOf(address validator) external view returns (uint256 amount);

    /// @notice returns the amount staked by a validator for a child chain
    function stakeOf(address validator, uint256 id) external view returns (uint256 amount);

    /// @notice returns the child chain manager contract for a child chain
    function managerOf(uint256 id) external view returns (IChildChainManager manager);

    /// @notice returns the child id for a child chain manager contract
    function idFor(address manager) external view returns (uint256 id);

    function validatorShare(uint256 id, address validatorId) external view returns (address validator);
}
