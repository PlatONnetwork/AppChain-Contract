pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";
import "../src/rootchain/staking/CustomChildChainManager.sol";
import "@openzeppelin-upgradeable/contracts/access/Ownable2StepUpgradeable.sol";

contract MyTest is Test {
    // function testData() public {
    //     address validator = 0xFA66dAa530328D0d914B6652e4B64B00d84e3a1a;
    //     uint256 amount = 99;
    //     bytes32 _ADDSTAKE_SIG = keccak256("ADDSTAKE");
    //     bytes memory data = abi.encode(_ADDSTAKE_SIG, validator, amount);
    //     console.log("SIGN:");
    //     console.logBytes32(_ADDSTAKE_SIG);
    //     console.log("data:");
    //     console.logBytes(data);
    // }

    function testEncodeCall() public {
        // bytes memory data1 = abi.encodeCall(Ownable2StepUpgradeable.transferOwnership, (address(0x11)));
        // bytes memory data2 = abi.encode(bytes4(keccak256("transferOwnership(address)")), address(0x11));
        // bytes memory data2 = abi.encode(bytes4(keccak256("transferOwnership(address)")), (address(0x11)));
        //  bytes memory data2 = abi.encode(keccak256("transferOwnership(address)"), address(0x11));
        // bytes memory data2 = abi.encodePacked(bytes4(keccak256("transferOwnership(address)")), address(0x11));

        // console.logBytes(data1);
        // console.logBytes(data2);
        // assertEq0(data1, data2);

        console.log("this:", address(this));
        CustomChildChainManager _customChildChainManager = new CustomChildChainManager();
        _customChildChainManager.initialize(address(this), address(this), address(this), address(this), address(this));

        address owner = _customChildChainManager.owner();
        address pendingowner = _customChildChainManager.pendingOwner();

        console.log("owner:", owner);
        console.log("pending owner:", pendingowner);
        assertEq(pendingowner, address(0x0));

        _customChildChainManager.transferOwnership(address(0x11));

        pendingowner = _customChildChainManager.pendingOwner();

        console.log("owner:", owner);
        console.log("pending owner:", pendingowner);
        assertEq(pendingowner, address(0x11));

        bytes memory data = abi.encodeCall(Ownable2StepUpgradeable.transferOwnership, (address(0x22)));
        address(_customChildChainManager).call(data);

        pendingowner = _customChildChainManager.pendingOwner();

        console.log("owner:", owner);
        console.log("pending owner:", pendingowner);
        assertEq(pendingowner, address(0x22));

        data = abi.encodeWithSelector(bytes4(keccak256("transferOwnership(address)")), address(0x33));

        address(_customChildChainManager).call(data);

        pendingowner = _customChildChainManager.pendingOwner();

        console.log("owner:", owner);
        console.log("pending owner:", pendingowner);
        assertEq(pendingowner, address(0x33));
    }
}
