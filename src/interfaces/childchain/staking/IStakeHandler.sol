pragma solidity ^0.8.20;

import "../IL1StateReceiver.sol";

struct ValidatorInit {
    address benefit;
    // uint256[2] signerkey; // ecdsa keySize: 64 bytes
    // uint128[3] blsKey; // bls keySize: 48 bytes
    uint256 stakePower;
    uint256 delegationPower;
    bytes signerKey; // ecdsa keySize: 64 bytes
    uint256[2] blsKey; // bls keySize: 48 bytes
}

struct Epoch {
    uint256 startBlock;
    uint256 endBlock;
    bytes32 epochRoot;
}

interface IStakeHandler is IL1StateReceiver {
    event NewEpoch(uint256 indexed id, uint256 indexed startBlock, uint256 indexed endBlock, bytes32 epochRoot);
    event Slashed(uint256 indexed exitId, address[] validators, uint256[] amounts);
    event UnStaked(address validator);
    event UnDelegated(address validator, address delegater);
    event StakeWithdrawalRegistered(address indexed account, uint256 amount);
    event StakeWithdrawal(address indexed account, uint256 amount);
    event DelegateWithdrawalRegistered(address indexed account, address indexed validator, uint256 amount);
    event DelegateWithdrawal(address indexed account, address indexed validator, uint256 amount);

    /// @notice commits a new epoch
    /// @dev system call
    function commitEpoch(uint256 id, Epoch calldata epoch, uint256 epochSize) external;

    /// @notice initialises slashing process
    /// @dev system call,
    /// @dev given list of validators are slashed on L2
    /// subsequently after their stake is slashed on L1
    /// @param validators list of validators to be slashed
    function slash(address[] calldata validators) external;

    /// @notice allows a validator to announce their intention to withdraw a given amount of tokens
    /// @dev initializes a waiting period before the tokens can be withdrawn
    function unstake(address validator, uint256 amount) external;

    function undelegate(address validator, uint256 amount) external;

    /// @notice allows a validator to complete a withdrawal
    function withdrawUnstake() external; // only owner of validator call

    function withdrawUndelegate() external; // only delegater call

    /**
     * @notice Calculates how much can be withdrawn for account in this epoch.
     * @param account The account to calculate amount for
     * @return Amount withdrawable
     */
    function withdrawableOfStake(address account) external view returns (uint256); // only owner of validator call

    function withdrawableOfDelegate(address account) external view returns (uint256); // only delegater call

    /**
     * @notice Calculates how much is yet to become withdrawable for account.
     * @param account The account to calculate amount for
     * @return Amount not yet withdrawable
     */
    function pendingWithdrawalsOfStake(address account) external view returns (uint256); // only owner of validator call

    function pendingWithdrawalsOfDelegate(address account) external view returns (uint256); // only delegater call
}
