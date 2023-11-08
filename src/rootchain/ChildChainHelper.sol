// SPDX-License-Identifier: MIT
pragma solidity 0.8.19;

import {Initializable} from "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import {Address} from "@openzeppelin/contracts/utils/Address.sol";
import {ICheckpointManager} from "../interfaces/rootchain/ICheckpointManager.sol";
import {IChildChainHelper} from "../interfaces/rootchain/IChildChainHelper.sol";

contract ChildChainHelper is IChildChainHelper, Initializable {
    mapping(uint256 => bool) public processedHandles;
    ICheckpointManager public checkpointManager;
    address public caller;

    event HandleProcessed(uint256 indexed id, bool indexed success, bytes returnData);

    modifier onlyInitialized() {
        require(address(checkpointManager) != address(0), "ChildChainHelper: NOT_INITIALIZED");

        _;
    }

    /**
     * @notice Initialize the contract with the checkpoint manager address
     * @dev The checkpoint manager contract must be deployed first
     * @param newCheckpointManager Address of the checkpoint manager contract
     */
    function initialize(address newCheckpointManager) external initializer {
        require(
            newCheckpointManager != address(0) && Address.isContract(newCheckpointManager),
            "ChildChainHelper: INVALID_ADDRESS"
        );
        checkpointManager = ICheckpointManager(newCheckpointManager);
    }

    /**
     * @inheritdoc IChildChainHelper
     */
    function handle(uint256 blockNumber, uint256 leafIndex, bytes calldata unhashedLeaf, bytes32[] calldata proof)
        external
        onlyInitialized
    {
        _handle(blockNumber, leafIndex, unhashedLeaf, proof, false);
    }

    /**
     * @inheritdoc IChildChainHelper
     */
    function batchHandle(BatchHandleInput[] calldata inputs) external onlyInitialized {
        uint256 length = inputs.length;

        for (uint256 i = 0; i < length;) {
            _handle(inputs[i].blockNumber, inputs[i].leafIndex, inputs[i].unhashedLeaf, inputs[i].proof, true);
            unchecked {
                ++i;
            }
        }
    }

    function _handle(
        uint256 blockNumber,
        uint256 leafIndex,
        bytes calldata unhashedLeaf,
        bytes32[] calldata proof,
        bool isBatch
    ) private {
        (uint256 id, address sender, address receiver, bytes memory data) =
            abi.decode(unhashedLeaf, (uint256, address, address, bytes));
        if (isBatch) {
            if (processedHandles[id]) {
                return;
            }
        } else {
            require(!processedHandles[id], "ChildChainHelper: HANDLE_ALREADY_PROCESSED");
        }

        // slither-disable-next-line calls-loop
        require(
            checkpointManager.getEventMembershipByBlockNumber(blockNumber, keccak256(unhashedLeaf), leafIndex, proof),
            "ChildChainHelper: INVALID_PROOF"
        );

        processedHandles[id] = true;

        // slither-disable-next-line costly-loop
        caller = msg.sender;
        // slither-disable-next-line calls-loop,low-level-calls,reentrancy-events,reentrancy-no-eth,reentrancy-benign
        (bool success, bytes memory returnData) =
            receiver.call(abi.encodeWithSignature("onL2StateReceive(uint256,address,bytes)", id, sender, data));
        // slither-disable-next-line costly-loop
        caller = address(0);

        // if state sync fails, revert flag
        if (!success) processedHandles[id] = false;

        emit HandleProcessed(id, success, returnData);
    }

    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
