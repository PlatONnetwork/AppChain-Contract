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
    }

    function testPublicKeyToAddress() public {
        // address: 0x5AC3D0154832bA77CB34c5de3Ef67f1acfbd4730
        bytes memory pubKey = abi.encodePacked(
            hex"16c40d112c68f882b9304eeacb96fce2a5516b961619cdbd9cfb2f5c7160afb1499f8c2d4778f306177ea61bf49e6c55ddbd11beda16131809fa7e92338a6154"
        );
        console.log("publicKey");
        console.logBytes(pubKey);
        console.log("publicKey length", pubKey.length);
        console.log("address", address(uint160(uint256(keccak256(pubKey)))));
    }

    function testEncodeStateSyncForStake() public {
        bytes memory pubKey = abi.encodePacked(
            hex"c176a1fc403390196ad34a7c359584351b96c26bfd2aa6141d73201583478e6886c30f61e44264bf65aae3739c07d5c13deee0315f11b7baa5b1c4745e0839a8"
        );
        bytes memory blsKey = abi.encodePacked(
            hex"aaaa15e874faacba16fd8d0d5fd28102d02014e21c891b9ad736724b3a892e52e4808cd0e5d79c25a328f7baaacfa1a3"
        );
        address owner = address(0xcE7954b1EC63f7E100b33ad6fc350026953Ec726);
        uint256 amount = 1000000000;
        uint256 commissionRate = 80;
        address validator = address(uint160(uint256(keccak256(pubKey))));

        console.log("validator", validator);

        bytes32 _STAKE_SIG = keccak256("STAKE");
        bytes memory data = abi.encode(_STAKE_SIG, validator, owner, amount, commissionRate, blsKey, pubKey);

        console.log("stateSync data for stake");
        console.logBytes(data);
    }
}
