pragma solidity ^0.8.22;

import "../../interfaces/childchain/staking/IStakeHandler.sol";

contract StakeHandler is IStakeHandler {
    function onStateReceive(uint256 id, address sender, bytes calldata data) external {}

    /// @notice commits a new epoch
    /// @dev system call
    function commitEpoch(uint256 id, Epoch calldata epoch, uint256 epochSize) external {}

    /// @notice initialises slashing process
    /// @dev system call,
    /// @dev given list of validators are slashed on L2
    /// subsequently after their stake is slashed on L1
    /// @param validators list of validators to be slashed
    function slash(address[] calldata validators) external {}

    /// @notice allows a validator to announce their intention to withdraw a given amount of tokens
    /// @dev initializes a waiting period before the tokens can be withdrawn
    function unstake(address validator, uint256 amount) external {}

    function undelegate(address validator, uint256 amount) external {}

    /// @notice allows a validator to complete a withdrawal
    function withdrawUnstake() external {} // only owner of validator call

    function withdrawUndelegate() external {} // only delegater call

    /**
     * @notice Calculates how much can be withdrawn for account in this epoch.
     * @param account The account to calculate amount for
     * @return Amount withdrawable
     */
    function withdrawableOfStake(address account) external view returns (uint256) {
        return 0;
    } // only owner of validator call

    function withdrawableOfDelegate(address account) external view returns (uint256) {
        return 0;
    } // only delegater call

    /**
     * @notice Calculates how much is yet to become withdrawable for account.
     * @param account The account to calculate amount for
     * @return Amount not yet withdrawable
     */
    function pendingWithdrawalsOfStake(address account) external view returns (uint256) {
        return 0;
    } // only owner of validator call

    function pendingWithdrawalsOfDelegate(address account) external view returns (uint256) {
        return 0;
    } // only delegater call
}
