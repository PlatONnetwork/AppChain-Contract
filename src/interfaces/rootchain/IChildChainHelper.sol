pragma solidity ^0.8.20;

interface IChildChainHelper {
    struct BatchHandleInput {
        uint256 blockNumber;
        uint256 leafIndex;
        bytes unhashedLeaf;
        bytes32[] proof;
    }

    /**
     * @notice Returns the address that called the handle function
     * @dev only available in the context of the handle function
     * @return address of the caller
     */
    function caller() external view returns (address);

    /**
     * @notice Perform an handle for one event
     * @param blockNumber Block number of the handle event on L2
     * @param leafIndex Index of the leaf in the handle event Merkle tree
     * @param unhashedLeaf ABI-encoded handle event leaf
     * @param proof Proof of the event inclusion in the tree
     */
    function handle(uint256 blockNumber, uint256 leafIndex, bytes calldata unhashedLeaf, bytes32[] calldata proof)
        external;

    /**
     * @notice Perform a batch handle for multiple events
     * @param inputs Batch handle inputs for multiple event leaves
     */
    function batchHandle(BatchHandleInput[] calldata inputs) external;
}
