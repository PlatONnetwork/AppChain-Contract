pragma solidity ^0.8.20;

struct Uptime {
    address validator;
    uint256 signedBlocks;
}

interface IRewardManager {
    event RewardDistributed(uint256 indexed epochId, uint256 totalReward);

    // /// @notice distributes reward for the given epoch
    // /// @dev transfers funds from sender to this contract
    // /// @param uptime uptime data for every validator
    // function distributeRewardFor(uint256 epochId, Uptime[] calldata uptime, uint256 epochSize) external;

    /// @notice withdraws pending rewards for the sender (validator)
    function withdrawStakeReward() external; // only stake benefit call

    function withdrawDelegateReward() external; // only delegater call

    /// @notice returns the total reward paid for the given epoch
    function paidRewardPerEpoch(uint256 epochId) external view returns (uint256);

    /// @notice returns the pending reward for the given account(validator)
    function pendingRewards(address account) external view returns (uint256);
}
