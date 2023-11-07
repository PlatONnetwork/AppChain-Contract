pragma solidity 0.8.19;

import {IStateSender} from "../interfaces/common/IStateSender.sol";
import {Context} from "@openzeppelin/contracts/utils/Context.sol";

contract StateSender is IStateSender {
    uint256 public constant MAX_LENGTH = 2048;
    uint256 public counter;

    event StateSynced(uint256 indexed id, address indexed sender, address indexed receiver, bytes data);

    /**
     *
     * @notice Generates sync state event based on receiver and data.
     * Anyone can call this method to emit an event. Receiver on root should add check based on sender.
     *
     * @param receiver Receiver address on root chain
     * @param data Data to send on root chain
     *
     */
    function syncState(address receiver, bytes calldata data) external {
        // check receiver
        require(receiver != address(0), "INVALID_RECEIVER");
        // check data length
        require(data.length <= MAX_LENGTH, "EXCEEDS_MAX_LENGTH");

        // State sync id will start with 1
        emit StateSynced(++counter, _msgSender(), receiver, data);
    }

    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
