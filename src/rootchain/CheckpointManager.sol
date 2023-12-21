pragma solidity ^0.8.20;

import {Initializable} from "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import {Arrays} from "@openzeppelin/contracts/utils/Arrays.sol";
import {RLPEncode} from "../common/RLPEncode.sol";
import {Merkle} from "../common/Merkle.sol";
import {IBLS} from "../interfaces//common/IBLS.sol";
import {ICheckpointManager} from "../interfaces/rootchain/ICheckpointManager.sol";

contract CheckpointManager is ICheckpointManager, Initializable {
    using Arrays for uint256[];
    using RLPEncode for bytes;
    using RLPEncode for bytes[];
    using RLPEncode for uint256;
    using Merkle for bytes32;

    uint256 public chainId;
    uint256 public currentEpoch;
    uint256 public currentValidatorSetLength;
    uint256 public currentCheckpointBlockNumber;
    IBLS public bls;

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
    function initialize(IBLS newBls, uint256 chainId_, Validator[] calldata newValidatorSet) external initializer {
        if (_INITIALIZER != address(0)) require(msg.sender == _INITIALIZER, "CheckpointManager: INVALID INITIALIZER");

        bls = newBls;
        // slither-disable-start events-maths
        chainId = chainId_;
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
        bytes32[] calldata proof
    ) external {
        require(currentValidatorSetHash == checkpointMetadata.currentValidatorSetHash, "INVALID_VALIDATOR_SET_HASH");

        bytes32 nextValidatorSetHash = keccak256(abi.encode(newValidatorSet));
        bytes[] memory checkpointData = new bytes[](9);
        checkpointData[0] = chainId.encodeUint();
        checkpointData[1] = uint256(checkpoint.epoch).encodeUint();
        checkpointData[2] = uint256(checkpoint.viewNumber).encodeUint();
        checkpointData[3] = uint256(checkpointMetadata.blockIndex).encodeUint();
        checkpointData[4] = uint256(checkpoint.blockNumber).encodeUint();
        checkpointData[5] = abi.encodePacked(checkpointMetadata.blockHash).encodeBytes();
        checkpointData[6] = abi.encodePacked(checkpointMetadata.currentValidatorSetHash).encodeBytes();
        checkpointData[7] = abi.encodePacked(nextValidatorSetHash).encodeBytes();
        checkpointData[8] = abi.encodePacked(checkpoint.eventRoot).encodeBytes();

        bytes32 extendHash = keccak256(checkpointData.encodeList());
        bool isMember = extendHash.checkMembership(leafIndex, checkpoint.extendRoot, proof);
        require(isMember, "INVALID_EXTEND_ROOT");

        bytes[] memory vote = new bytes[](6);
        vote[0] = uint256(checkpoint.epoch).encodeUint();
        vote[1] = uint256(checkpoint.viewNumber).encodeUint();
        vote[2] = abi.encodePacked(checkpointMetadata.blockHash).encodeBytes();
        vote[3] = uint256(checkpoint.blockNumber).encodeUint();
        vote[4] = uint256(checkpointMetadata.blockIndex).encodeUint();
        vote[5] = abi.encodePacked(checkpoint.extendRoot).encodeBytes();

        bytes32 hash = keccak256(vote.encodeList());

        _verifySignature(hash, signature, bitmap);

        uint256 prevEpoch = currentEpoch;

        _verifyCheckpoint(prevEpoch, checkpoint);

        checkpoints[checkpoint.epoch] = checkpoint;

        if (checkpoint.epoch > prevEpoch) {
            // if new epoch, push new end block
            checkpointBlockNumbers.push(checkpoint.blockNumber);
            ++currentEpoch;
        } else {
            // update last end block if updating event root for epoch
            checkpointBlockNumbers[checkpointBlockNumbers.length - 1] = checkpoint.blockNumber;
        }

        currentCheckpointBlockNumber = checkpoint.blockNumber;

        _setNewValidatorSet(newValidatorSet);

        emit CheckpointSubmitted(checkpoint.epoch, checkpoint.blockNumber, checkpoint.eventRoot);
    }

    /**
     * @notice Function to get if a event is part of the event root for a block number
     * @param blockNumber The block number to get the event root from (i.e. blockN <-- eventRoot --> blockN+M)
     * @param leaf The leaf of the event (keccak256-encoded log)
     * @param leafIndex The leaf index of the event in the Merkle root tree
     * @param proof The proof for leaf membership in the event root tree
     */
    function getEventMembershipByBlockNumber(
        uint256 blockNumber,
        bytes32 leaf,
        uint256 leafIndex,
        bytes32[] calldata proof
    ) external view returns (bool) {
        bytes32 eventRoot = getEventRootByBlock(blockNumber);
        require(eventRoot != bytes32(0), "NO_EVENT_ROOT_FOR_BLOCK_NUMBER");
        return leaf.checkMembership(leafIndex, eventRoot, proof);
    }

    /**
     * @notice Function to get if a event is part of the event root for an epoch
     * @param epoch The epoch id to get the event root for
     * @param leaf The leaf of the event (keccak256-encoded log)
     * @param leafIndex The leaf index of the event in the Merkle root tree
     * @param proof The proof for leaf membership in the event root tree
     */
    function getEventMembershipByEpoch(uint256 epoch, bytes32 leaf, uint256 leafIndex, bytes32[] calldata proof)
        external
        view
        returns (bool)
    {
        bytes32 eventRoot = checkpoints[epoch].eventRoot;
        require(eventRoot != bytes32(0), "NO_EVENT_ROOT_FOR_EPOCH");
        return leaf.checkMembership(leafIndex, eventRoot, proof);
    }

    /**
     * @notice Function to get the checkpoint block number for a block number.
     * It finds block number which is greater or equal than provided one in checkpointBlockNumbers array.
     * @param blockNumber The block number to get the checkpoint block number for
     * @return bool If block number was checkpointed
     * @return uint256 The checkpoint block number
     */
    function getCheckpointBlock(uint256 blockNumber) external view returns (bool, uint256) {
        uint256 checkpointBlockIdx = checkpointBlockNumbers.findUpperBound(blockNumber);
        if (checkpointBlockIdx == checkpointBlockNumbers.length) {
            return (false, 0);
        }
        return (true, checkpointBlockNumbers[checkpointBlockIdx]);
    }

    /**
     * @notice Function to get the event root for a block number
     * @param blockNumber The block number to get the event root for
     */
    function getEventRootByBlock(uint256 blockNumber) public view returns (bytes32) {
        return checkpoints[checkpointBlockNumbers.findUpperBound(blockNumber) + 1].eventRoot;
    }

    /**
     * @notice Internal function that asserts that the signature is valid and that the required threshold is met
     * @param message The message that was signed by validators (i.e. checkpoint hash)
     * @param signature The aggregated signature submitted by the proposer
     */
    function _verifySignature(bytes32 message, bytes calldata signature, bytes calldata bitmap) private view {
        uint256 length = currentValidatorSetLength;
        IBLS.G1Point memory aggPublicKey;
        for (uint256 i = 0; i < length;) {
            if (_getValueFromBitmap(bitmap, i)) {
                if (i == 0) {
                    aggPublicKey = bls.decodeG1Point(currentValidatorSet[i].blsKey);
                } else {
                    IBLS.G1Point memory g1 = bls.decodeG1Point(currentValidatorSet[i].blsKey);
                    aggPublicKey = bls.g1Add(aggPublicKey, g1);
                }
            }
            unchecked {
                i++;
            }
        }

        bool result = bls.verify(aggPublicKey, message, signature);
        require(result, "SIGNATURE_VERIFICATION_FAILED");
    }

    function _setNewValidatorSet(Validator[] calldata newValidatorSet) private {
        uint256 length = newValidatorSet.length;
        currentValidatorSetLength = length;
        currentValidatorSetHash = keccak256(abi.encode(newValidatorSet));
        for (uint256 i = 0; i < length; ++i) {
            require(newValidatorSet[i].blsKey.length == 96, "incorrectly sized public key");
            currentValidatorSet[i] = newValidatorSet[i];
        }
    }

    /**
     * @notice Internal function that performs checks on the checkpoint
     * @param prevId Current checkpoint ID
     * @param checkpoint The checkpoint to store
     */
    function _verifyCheckpoint(uint256 prevId, Checkpoint calldata checkpoint) private view {
        Checkpoint memory oldCheckpoint = checkpoints[prevId];
        require(
            checkpoint.epoch == oldCheckpoint.epoch || checkpoint.epoch == (oldCheckpoint.epoch + 1), "INVALID_EPOCH"
        );
        require(checkpoint.blockNumber > oldCheckpoint.blockNumber, "EMPTY_CHECKPOINT");
    }

    function _getValueFromBitmap(bytes calldata bitmap, uint256 index) private pure returns (bool) {
        uint256 byteNumber = index / 8;
        uint8 bitNumber = uint8(index % 8);

        if (byteNumber >= bitmap.length) {
            return false;
        }

        // Get the value of the bit at the given 'index' in a byte.
        return uint8(bitmap[byteNumber]) & (1 << bitNumber) > 0;
    }
}
