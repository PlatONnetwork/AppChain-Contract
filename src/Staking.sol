pragma solidity 0.8.19;

import "solidity-rlp-encode/RLPEncode.sol" as RLPEncode;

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
        uint256[2] blsKey;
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
    using RLPEncode for bytes;
    using RLPEncode for bytes[];
    using RLPEncode for uint256;

    uint256 public chainId;
    uint256 public currentEpoch;
    uint256 public currentValidatorSetLength;
    uint256 public currentCheckpointBlockNumber;

    mapping(uint256 => Checkpoint) public checkpoints; // epochId -> root
    mapping(uint256 => Validator) public currentValidatorSet;
    uint256[] public checkpointBlockNumbers;
    bytes32 public currentValidatorSetHash;

    address private immutable _INITIALIZER;

    /// @notice If the contract is meant to be initialized at a later time, specifiy the address that will initialize it.
    /// @notice Otherwise, pass `address(0)`.
    constructor(address INITIALIZER) {
        // slither-disable-next-line missing-zero-check
        _INITIALIZER = INITIALIZER;
    }

    /**
     * @notice Initialization function for CheckpointManager
     * @dev Contract can only be initialized once
     * @param chainId_ Chain ID of the child chain
     */
    function initialize(
        uint256 chainId_,
        Validator[] calldata newValidatorSet
    ) external initializer {
        if (_INITIALIZER != address(0)) require(msg.sender == _INITIALIZER);

        // slither-disable-start events-maths
        chainId = chainId_;
        currentValidatorSetLength = newValidatorSet.length;
        _setNewValidatorSet(newValidatorSet);
        // slither-disable-end events-maths
    }

    function submit(
        CheckpointMetadata calldata checkpointMetadata,
        Checkpoint calldata checkpoint,
        bytes calldata signature,
        bytes calldata bitmap,
        Validator[] calldata newValidatorSet,
        uint256 leafIndex,
        bytes32[] calldata proorf
    ) external {
        require(
            currentValidatorSetHash ==
                checkpointMetadata.currentValidatorSetHash,
            "INVALID_VALIDTOR_SET_HASH"
        );

        bytes32 nextValidatorSetHash = keccak256(abi.encode(newValidatorSet));
        bytes[] memory checkpointData = new bytes[](8);
        checkpointData[0] = checkpoint.epoch.encodeUint();
        checkpointData[1] = checkpoint.viewNumber.encodeUint();
        checkpointData[2] = checkpointMetadata.blockIndex.encodeUint();
        checkpointData[3] = checkpoint.blockNumber.encodeUint();
        checkpointData[4] = abi
            .encodePacked(checkpointMetadata.blockHash)
            .encodeBytes();
        checkpointData[5] = abi
            .encodePacked(checkpointMetadata.currentValidatorSetHash)
            .encodeBytes();
        checkpointData[6] = abi
            .encodePacked(nextValidatorSetHash)
            .encodeBytes();
        checkpointData[7] = abi
            .encodePacked(checkpoint.eventRoot)
            .encodeBytes();

        bytes memory extendHash = abi.encode(
            keccak256(checkpointData.encodeList())
        );

        bytes[] memory vote = new bytes[](6);
        vote[0] = checkpoint.epoch.encodeUint();
        vote[1] = checkpoint.viewNumber.encodeUint();
        vote[2] = abi.encodePacked(checkpointMetadata.blockHash).encodeBytes();
        vote[3] = checkpoint.blockNumber.encodeUint();
        vote[4] = checkpointMetadata.blockIndex.encodeUint();
        vote[5] = extendHash.encodeBytes();

        bytes memory hash = abi.encode(keccak256(vote.encodeList()));
    }

    /**
     * @notice Internal function that performs checks on the checkpoint
     * @param prevId Current checkpoint ID
     * @param checkpoint The checkpoint to store
     */
    function _verifyCheckpoint(
        uint256 prevId,
        Checkpoint calldata checkpoint
    ) private view {
        Checkpoint memory oldCheckpoint = checkpoints[prevId];
        require(
            checkpoint.epoch == oldCheckpoint.epoch ||
                checkpoint.epoch == (oldCheckpoint.epoch + 1),
            "INVALID_EPOCH"
        );
        require(
            checkpoint.blockNumber > oldCheckpoint.blockNumber,
            "EMPTY_CHECKPOINT"
        );
    }

    function _getValueFromBitmap(
        bytes calldata bitmap,
        uint256 index
    ) private pure returns (bool) {
        uint256 byteNumber = index / 8;
        uint8 bitNumber = uint8(index % 8);

        if (byteNumber >= bitmap.length) {
            return false;
        }

        // Get the value of the bit at the given 'index' in a byte.
        return uint8(bitmap[byteNumber]) & (1 << bitNumber) > 0;
    }
}
