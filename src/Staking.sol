pragma solidity 0.8.19;

interface ICheckpointManager {
    struct Checkpoint {
        uint256 epoch;
        uint256 blockNumber;
        bytes32 eventRoot;
    }

    struct CheckpointMetadata {
        bytes32 blockHash;
        uint256 blockRound;
        bytes32 currentValidatorSetHash;
    }

    struct Validator {
        address _address;
        uint256[4] blsKey;
        uint256 votingPower;
    }

    function submit(
        CheckpointMetadata calldata checkpointMetadata,
        Checkpoint calldata checkpoint,
        bytes calldata signature,
        bytes calldata bitmap,
        Validator[] calldata newValidatorSet,
        uint256 leafIndex,
        bytes32[] calldata proof
    ) external;
}

contract CheckpointManager is ICheckpointManager {
    function submit(
        CheckpointMetadata calldata checkpointMetadata,
        Checkpoint calldata checkpoint,
        bytes calldata signature,
        bytes calldata bitmap,
        Validator[] calldata newValidatorSet,
        uint256 leafIndex,
        bytes32[] calldata proorf
    ) external {}
}
