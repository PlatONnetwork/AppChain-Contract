pragma solidity ^0.8.20;

import "../../common/B12.sol";

interface IBLS {
    function verify(uint256[2] memory pubkey, bytes32 message, bytes memory signature)
        external
        view
        returns (bool success);
    function pubkeyAdd(uint256[2] memory a, uint256[2] memory b) external pure returns (uint256[2] memory c);
}
