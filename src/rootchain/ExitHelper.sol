pragma solidity ^0.8.20;

import "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts/utils/Address.sol";
import "../interfaces/rootchain/ICheckpointManager.sol";
import "../interfaces/rootchain/IExitHelper.sol";

contract ExitHelper is IExitHelper, Initializable {
    mapping(uint256 => bool) public processedExits;
    ICheckpointManager public checkpointManager;
    address public caller;

    modifier onlyInitialized() {
        require(address(checkpointManager) != address(0), "ExitHelper: NOT_INITIALIZED");

        _;
    }

    constructor() {
        _disableInitializers(); // To prevent the implementation contract from being used.
    }

    /**
     * @notice Initialize the contract with the checkpoint manager address
     * @dev The checkpoint manager contract must be deployed first
     * @param newCheckpointManager Address of the checkpoint manager contract
     */
    function initialize(address newCheckpointManager) external initializer {
        require(
            newCheckpointManager != address(0) && Address.isContract(newCheckpointManager),
            "ExitHelper: INVALID_CHECKPOINT_MANAGER"
        );
        checkpointManager = ICheckpointManager(newCheckpointManager);
    }

    /**
     * @inheritdoc IExitHelper
     */
    function exit(uint256 blockNumber, uint256 leafIndex, bytes calldata unhashedLeaf, bytes32[] calldata proof)
        external
        onlyInitialized
    {
        _exit(blockNumber, leafIndex, unhashedLeaf, proof, false);
    }

    /**
     * @inheritdoc IExitHelper
     */
    function batchExit(BatchExitInput[] calldata inputs) external onlyInitialized {
        uint256 length = inputs.length;

        for (uint256 i = 0; i < length;) {
            _exit(inputs[i].blockNumber, inputs[i].leafIndex, inputs[i].unhashedLeaf, inputs[i].proof, true);
            unchecked {
                ++i;
            }
        }
    }

    function _exit(
        uint256 blockNumber,
        uint256 leafIndex,
        bytes calldata unhashedLeaf,
        bytes32[] calldata proof,
        bool isBatch
    ) private {
        (uint256 id, address sender, address receiver, bytes memory data) =
            abi.decode(unhashedLeaf, (uint256, address, address, bytes));
        if (isBatch) {
            if (processedExits[id]) {
                return;
            }
        } else {
            require(!processedExits[id], "ExitHelper: EXIT_ALREADY_PROCESSED");
        }

        // slither-disable-next-line calls-loop
        require(
            checkpointManager.getEventMembershipByBlockNumber(blockNumber, keccak256(unhashedLeaf), leafIndex, proof),
            "ExitHelper: INVALID_PROOF"
        );

        processedExits[id] = true;

        // slither-disable-next-line costly-loop
        caller = msg.sender;
        // slither-disable-next-line calls-loop,low-level-calls,reentrancy-events,reentrancy-no-eth,reentrancy-benign
        (bool success, bytes memory returnData) =
            receiver.call(abi.encodeWithSignature("onL2StateReceive(uint256,address,bytes)", id, sender, data));
        // slither-disable-next-line costly-loop
        caller = address(0);

        // if state sync fails, revert flag
        if (!success) processedExits[id] = false;

        emit ExitProcessed(id, success, returnData);
    }

    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
