pragma solidity ^0.8.20;

import "../IL1StateReceiver.sol";

struct ValidatorInit {
    address benefit;
    // uint256[2] signerkey; // ecdsa keySize: 64 bytes
    // uint128[3] blsKey; // bls keySize: 48 bytes
    uint256 stakePower;
    uint256 delegationPower;
    bytes signerKey; // ecdsa keySize: 64 bytes
    bytes blsKey; // bls keySize: 48 bytes
}

struct Epoch {
    uint256 startBlock;
    uint256 endBlock;
    bytes32 epochRoot;
}

interface IStakeModule is IL1StateReceiver {
    event NewEpoch(uint256 indexed id, uint256 indexed startBlock, uint256 indexed endBlock, bytes32 epochRoot);
    event Slashed(uint256 indexed exitId, address[] validators);
    event UnStaked(address validator);
    // @todo maybe deleted
    event WithdrawalRegistered(address indexed account, uint256 amount);
    event Withdrawal(address indexed account, uint256 amount);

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
    function unstake(uint256 amount) external;
}
