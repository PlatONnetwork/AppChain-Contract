pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";

contract MyTest is Test {
    function testData() public {
        address validator = 0xFA66dAa530328D0d914B6652e4B64B00d84e3a1a;
        uint256 amount = 99;
        bytes32 _ADDSTAKE_SIG = keccak256("ADDSTAKE");
        bytes memory data = abi.encode(_ADDSTAKE_SIG, validator, amount);
        console.log("SIGN:");
        console.logBytes32(_ADDSTAKE_SIG);
        console.log("data:");
        console.logBytes(data);
    }
}
