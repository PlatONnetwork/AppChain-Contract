pragma solidity 0.8.19;

import "Solidity-RLP/RLPReader.sol";

interface ICheckpointManager {
    struct Checkpoint {
        uint256 epoch;
      uint256 viewNumber;
        uint256 blockNumber;
        bytes32 eventRoot;
    }

    struct CheckpointMetadata {
        bytes32 blockHash;
        uint256 blockIndex;
        bytes32 currentValidatorSetHash;
    }

    struct Validator {
        address _address;
        uint256[4] blsKey;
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
    ) external {

    }
}
