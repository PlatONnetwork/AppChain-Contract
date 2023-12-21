pragma solidity ^0.8.20;

import "../../src/interfaces/rootchain/IExitHelper.sol";

contract MockExitHelper is IExitHelper {
    address public caller;

    function exit(uint256 blockNumber, uint256 leafIndex, bytes calldata unhashedLeaf, bytes32[] calldata proof)
        external
    {
        _exit(blockNumber, leafIndex, unhashedLeaf, proof, false);
    }

    function batchExit(BatchExitInput[] calldata inputs) external {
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

        // slither-disable-next-line costly-loop
        caller = msg.sender;
        // slither-disable-next-line calls-loop,low-level-calls,reentrancy-events,reentrancy-no-eth,reentrancy-benign
        (bool success, bytes memory returnData) =
            receiver.call(abi.encodeWithSignature("onL2StateReceive(uint256,address,bytes)", id, sender, data));
        // slither-disable-next-line costly-loop
        caller = address(0);

        emit ExitProcessed(id, success, returnData);
    }
}
