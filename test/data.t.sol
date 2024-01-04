pragma solidity ^0.8.20;

import {Test} from "forge-std/Test.sol";
import {console} from "forge-std/console.sol";
import "./common/Constant.sol";
import "./common/Types.sol";
import "../src/rootchain/staking/CustomChildChainManager.sol";
import "@openzeppelin-upgradeable/contracts/access/Ownable2StepUpgradeable.sol";

contract MyTest is Constant, Test {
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

    function testDecodeSlash() public {
        bytes32 _SLASH_SIG = keccak256("SLASH");
        console.log("slash sig", vm.toString(_SLASH_SIG));

        uint256 _slashingPercentage = 50;
        uint256 _slashIncentivePercentage = 30;

        bytes memory pubKey = abi.encodePacked(
            hex"7c278b7e4320528bdbf5c02db611282b431dbaec2509b1fbebe3de4be7442a4114f1c9970ffd0c589afa8ef6262692efd4edae5d77c87641f21f44b1d082c348"
        );
        address validator = address(uint160(uint256(keccak256(pubKey))));

        address[] memory addrs = new address[](1);
        addrs[0] = validator;

        console.log(
            "encode params:",
            vm.toString(validator),
            vm.toString(_slashingPercentage),
            vm.toString(_slashIncentivePercentage)
        );
        bytes memory encodeData = abi.encode(addrs, _slashingPercentage, _slashIncentivePercentage);

        console.logBytes(encodeData);

        (address[] memory validatorsToSlash, uint256 slashingPercentage, uint256 slashIncentivePercentage) =
            abi.decode(encodeData, (address[], uint256, uint256));

        console.log(
            "decode params:",
            vm.toString(validatorsToSlash[0]),
            vm.toString(slashingPercentage),
            vm.toString(slashIncentivePercentage)
        );

        /**
         *   slash sig 0x117f1d6f44fd34ccb7a58f1261fa59e5c4bf68e2712d65f246a8805167a93344
         *   encode params: 0x97AB3d4f7F5051F127b0e9f8d10772125D94D65b 50 30
         *   0x00000000000000000000000000000000000000000000000000000000000000600000000000000000000000000000000000000000000000000000000000000032000000000000000000000000000000000000000000000000000000000000001e000000000000000000000000000000000000000000000000000000000000000100000000000000000000000097ab3d4f7f5051f127b0e9f8d10772125d94d65b
         *   decode params: 0x97AB3d4f7F5051F127b0e9f8d10772125D94D65b 50 30
         */

        //-------------------------------------------------------
        // bytes memory encodeData = abi.encode(
        //     hex"000000000000000000000000000000000000000000000000600000000000000000000000000000000000000000000000000000000000000032000000000000000000000000000000000000000000000000000000000000001e000000000000000000000000000000000000000000000000000000000000000100000000000000000000000097ab3d4f7f5051f127b0e9f8d10772125d94d65b"
        // );

        // (address[] memory validatorsToSlash, uint256 slashingPercentage, uint256 slashIncentivePercentage) =
        //     abi.decode(encodeData, (address[], uint256, uint256));

        // console.log(
        //     "decode params:",
        //     vm.toString(validatorsToSlash[0]),
        //     vm.toString(slashingPercentage),
        //     vm.toString(slashIncentivePercentage)
        // );
    }

    function _extractStakeValidators() internal returns (uint256, ValidatorStake[] memory) {
        // console.log("start extract stake validators...");

        string memory root = vm.projectRoot();
        string memory stakeValidatorsFile = string.concat(root, "/test/testdata/stakeValidators.json");

        string memory json = vm.readFile(stakeValidatorsFile); // console.log("json", json);
        bytes memory data = vm.parseJson(json);

        ValidatorInfo[] memory _stakeValidatorInfos = abi.decode(data, (ValidatorInfo[]));

        ValidatorStake[] memory _stakeValidators = new ValidatorStake[](_stakeValidatorInfos.length);

        uint256 _totalStakeValidatorStakeAmount;

        for (uint256 i = 0; i < _stakeValidatorInfos.length; i++) {
            uint256 stakeAmount = _stakeValidatorInfos[i].stakeAmount;
            // console.log("stakeAmount:", vm.toString(stakeAmount));
            if (stakeAmount < minStake) stakeAmount = minStake;
            _stakeValidators[i] = ValidatorStake(
                _stakeValidatorInfos[i].owner,
                stakeAmount,
                _stakeValidatorInfos[i].commissionRate,
                _stakeValidatorInfos[i].pubKey,
                _stakeValidatorInfos[i].blsKey
            );

            _totalStakeValidatorStakeAmount += stakeAmount;
        }
        return (_totalStakeValidatorStakeAmount, _stakeValidators);
    }

    function _extractAddStakeOfValidators() internal returns (uint256, ValidatorAddStakeOption[] memory) {
        string memory root = vm.projectRoot();
        string memory addStakeOfValidatorsFile = string.concat(root, "/test/testdata/addStakeOfValidators.json");

        string memory json = vm.readFile(addStakeOfValidatorsFile);
        bytes memory data = vm.parseJson(json);

        ValidatorAddStakeOption[] memory _addStakeOfValidators = abi.decode(data, (ValidatorAddStakeOption[]));

        uint256 _totalAddStakeOfValidatorAmount;

        for (uint256 i = 0; i < _addStakeOfValidators.length; i++) {
            uint256 amount = _addStakeOfValidators[i].amount;

            if (amount < minStake) amount = minStake;

            _addStakeOfValidators[i].amount = amount;
            _totalAddStakeOfValidatorAmount += amount;
        }
        return (_totalAddStakeOfValidatorAmount, _addStakeOfValidators);
    }

    function testLogStakeForSyncState() public {
        (, ValidatorStake[] memory _stakeValidators) = _extractStakeValidators();

        for (uint256 i = 0; i < _stakeValidators.length; i++) {
            address validator = address(uint160(uint256(keccak256(_stakeValidators[i].pubKey))));
            bytes memory data = abi.encode(
                STAKE_SIG,
                validator,
                _stakeValidators[i].owner,
                _stakeValidators[i].stakeAmount,
                _stakeValidators[i].commissionRate,
                _stakeValidators[i].blsKey,
                _stakeValidators[i].pubKey
            );

            console.log(
                string.concat(
                    "validator stake stateSynced",
                    " ,validator: ",
                    vm.toString(validator),
                    " ,data: ",
                    vm.toString(data)
                )
            );
            console.log("\n");
        }
    }

    function testLogAddStake() public {
        (, ValidatorAddStakeOption[] memory _addStakeOfValidators) = _extractAddStakeOfValidators();

        for (uint256 i = 0; i < _addStakeOfValidators.length; i++) {
            bytes memory data =
                abi.encode(ADDSTAKE_SIG, _addStakeOfValidators[i].validatorAddr, _addStakeOfValidators[i].amount);
            console.log(
                string.concat(
                    "validator addStake stateSynced",
                    " ,validator: ",
                    vm.toString(_addStakeOfValidators[i].validatorAddr),
                    " ,data: ",
                    vm.toString(data)
                )
            );
            console.log("\n");
        }
    }
}
