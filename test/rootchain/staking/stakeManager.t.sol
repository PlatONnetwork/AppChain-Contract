pragma solidity ^0.8.20;

import "@openzeppelin-upgradeable/contracts/access/Ownable2StepUpgradeable.sol";
import "../../common/Constant.sol";
import "../../common/MockToken.sol";
import "../../common/MockExitHelper.sol";
import "../../common/MockRegistryFactory.sol";
import "../../common/Types.sol";
import "../../common/ExpectEvent.sol";
import "../../common/ExpectRevert.sol";
import "../../../src/rootchain/StateSender.sol";
import "../../../src/rootchain/registry/RegistryManager.sol";
import "../../../src/rootchain/staking/CustomChildChainManager.sol";
import "../../../src/rootchain/staking/StakeManager.sol";
import {RegistryInit} from "../../../src/interfaces/rootchain/registry/IRegistryManager.sol";
import "../../../src/interfaces/rootchain/staking/IStakeManager.sol";
import "forge-std/console.sol";

contract StakeManagerTest is Constant, ExpectEvent, ExpectRevert {
    MockToken internal _mockToken;
    RegistryManager internal _registryManager;
    CustomChildChainManager internal _customChildChainManager;
    StakeManager internal _stakeManager;
    StateSender internal _stateSender;
    MockExitHelper internal _exitHelper;

    ValidatorStake[] internal _genesisValidators;
    ValidatorStake[] internal _stakeValidators;

    uint256 internal _totalGenesisValidatorStakeAmount;
    uint256 internal _totalStakeValidatorStakeAmount;

    function setUp() public {
        // deploy token
        _mockToken = new MockToken();
        // deploy stateSender
        _stateSender = new StateSender();
        // deploy exitHelper
        _exitHelper = new MockExitHelper();
        // deploy registryFactory
        MockRegistryFactory _mockRegistryFactory = new MockRegistryFactory();

        // deploy and intialize registryManager
        _registryManager = new RegistryManager();
        _registryManager.initialize(owner, address(_mockRegistryFactory));

        // deploy and initialize stakeManager
        _stakeManager = new StakeManager();
        _stakeManager.initialize(address(_registryManager), minStake, minDelegate);

        // deploy and initialize customChildChainManager
        _customChildChainManager = new CustomChildChainManager();
        _customChildChainManager.initialize(
            owner,
            address(_stakeManager),
            address(_stateSender),
            address(_mockToken),
            childStakeHandler,
            address(_exitHelper)
        );

        vm.prank(owner);
        // create child chain
        _registryManager.registerChildChain(
            RegistryInit(
                childChainId,
                address(_mockToken),
                address(_stateSender),
                emptyCheckpointManagerAddress,
                address(_exitHelper),
                address(_customChildChainManager),
                address(_stakeManager),
                emptyDepositManagerAddress,
                emptyWithdrawManagerAddress
            )
        );

        extractGenesisValidators();
        extractStakeValidators();
    }

    function extractGenesisValidators() public {
        // console.log("start extract genesis validators...");

        string memory root = vm.projectRoot();
        string memory genesisValidatorsFile = string.concat(root, "/test/testdata/genesisValidators.json");

        string memory json = vm.readFile(genesisValidatorsFile); // console.log("json", json);
        bytes memory data = vm.parseJson(json);

        ValidatorInfo[] memory _genesisValidatorInfos = abi.decode(data, (ValidatorInfo[]));

        _genesisValidators = new ValidatorStake[](_genesisValidatorInfos.length);

        for (uint256 i = 0; i < _genesisValidatorInfos.length; i++) {
            uint256 stakeAmount = _genesisValidatorInfos[i].stakeAmount;
            if (stakeAmount < minStake) stakeAmount = minStake;
            _genesisValidators[i] = ValidatorStake(
                _genesisValidatorInfos[i].owner,
                stakeAmount,
                _genesisValidatorInfos[i].commissionRate,
                _genesisValidatorInfos[i].pubKey,
                _genesisValidatorInfos[i].blsKey
            );

            _totalGenesisValidatorStakeAmount += stakeAmount;
            // console.log("owner", _genesisValidatorInfos[i].owner);
            // console.log("stakeAmount", _genesisValidatorInfos[i].stakeAmount);
            // console.log("commissionRate", _genesisValidatorInfos[i].commissionRate);
            // console.log("pubKey");
            // console.logBytes(_genesisValidatorInfos[i].pubKey);
            // console.log("blsKey");
            // console.logBytes(_genesisValidatorInfos[i].blsKey);
        }
    }

    function extractStakeValidators() public {
        // console.log("start extract stake validators...");

        string memory root = vm.projectRoot();
        string memory stakeValidatorsFile = string.concat(root, "/test/testdata/stakeValidators.json");

        string memory json = vm.readFile(stakeValidatorsFile); // console.log("json", json);
        bytes memory data = vm.parseJson(json);

        ValidatorInfo[] memory _stakeValidatorInfos = abi.decode(data, (ValidatorInfo[]));

        _stakeValidators = new ValidatorStake[](_stakeValidatorInfos.length);

        for (uint256 i = 0; i < _stakeValidatorInfos.length; i++) {
            uint256 stakeAmount = _stakeValidators[i].stakeAmount;
            if (stakeAmount < minStake) stakeAmount = minStake;
            _stakeValidators[i] = ValidatorStake(
                _stakeValidatorInfos[i].owner,
                stakeAmount,
                _stakeValidatorInfos[i].commissionRate,
                _stakeValidatorInfos[i].pubKey,
                _stakeValidatorInfos[i].blsKey
            );

            _totalStakeValidatorStakeAmount += stakeAmount;
            // console.log("owner", _stakeValidatorInfos[i].owner);
            // console.log("stakeAmount", _stakeValidatorInfos[i].stakeAmount);
            // console.log("commissionRate", _stakeValidatorInfos[i].commissionRate);
            // console.log("pubKey");
            // console.logBytes(_stakeValidatorInfos[i].pubKey);
            // console.log("blsKey");
            // console.logBytes(_stakeValidatorInfos[i].blsKey);
        }
    }

    function testStakeForGenesisValidators() public {
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _totalGenesisValidatorStakeAmount);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _totalGenesisValidatorStakeAmount);
        for (uint256 i = 0; i < _genesisValidators.length; i++) {
            _stakeManager.stakeFor(_genesisValidators[i]);
        }
        vm.stopPrank();
        assertEq(_customChildChainManager.genesisSet().length, _genesisValidators.length);
    }

    function testCannotStakeForGenesisValidatorRepeat() public {
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _genesisValidators[0].stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _genesisValidators[0].stakeAmount * 2);
        _stakeManager.stakeFor(_genesisValidators[0]);

        assertEq(_customChildChainManager.genesisSet().length, 1);

        // repaet stake
        _revertAlreadyActivateValidator();
        _stakeManager.stakeFor(_genesisValidators[0]);

        vm.stopPrank();
    }

    function testCannotStakeForGenesisValidatorWhenFinalizeGenesisOnly() public {
        assertEq(_customChildChainManager.genesisSet().length, 0);

        vm.prank(owner);
        // stake genesis on but stake off
        _customChildChainManager.finalizeGenesis();

        // mint
        _mockToken.mint(gavin, _genesisValidators[0].stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _genesisValidators[0].stakeAmount * 2);

        // wait for genesis
        _revertWaitForGenesis();
        _stakeManager.stakeFor(_genesisValidators[0]);

        vm.stopPrank();
    }

    function testCannotStakeForGenesisValidatorWhenInvalidStakeAmount() public {
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _genesisValidators[0].stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _genesisValidators[0].stakeAmount * 2);

        // invalid stakeAmount
        _genesisValidators[0].stakeAmount = minStake - 1;
        _revertInvalidStakeAmount();
        _stakeManager.stakeFor(_genesisValidators[0]);

        vm.stopPrank();
    }

    function testCannotStakeForGenesisValidatorWhenInvalidCommissionRate() public {
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _genesisValidators[0].stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _genesisValidators[0].stakeAmount * 2);

        // invalid commissionRate
        _genesisValidators[0].commissionRate = 101; // 101%
        _revertInvalidCommissionRate();
        _stakeManager.stakeFor(_genesisValidators[0]);

        vm.stopPrank();
    }

    function testCannotStakeForGenesisValidatorWhenInvalidECDSAPubKey() public {
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _genesisValidators[0].stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _genesisValidators[0].stakeAmount * 2);

        // invalid ecdsa pubkey
        _genesisValidators[0].pubKey = emptyBytes; // empty bytes
        _revertInvalidECDSAPubkey();
        _stakeManager.stakeFor(_genesisValidators[0]);

        vm.stopPrank();
    }

    function testCannotStakeForGenesisValidatorWhenInvalidBLSPubKey() public {
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _genesisValidators[0].stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _genesisValidators[0].stakeAmount * 2);

        // invalid bls pubkey
        _genesisValidators[0].blsKey = emptyBytes; // empty bytes
        _revertInvalidBLSPubkey();
        _stakeManager.stakeFor(_genesisValidators[0]);

        vm.stopPrank();
    }

    function testCannotStakeForGenesisValidatorWhenInvalidStakeManager() public {
        StakeManager stakeManager = new StakeManager();
        stakeManager.initialize(address(_registryManager), minStake, minDelegate);

        // mint
        _mockToken.mint(gavin, _genesisValidators[0].stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(stakeManager), _genesisValidators[0].stakeAmount * 2);

        // invalid bls stakeManager
        _revertInvalidContractForRegistryManagerChildData();
        stakeManager.stakeFor(_genesisValidators[0]);

        vm.stopPrank();
    }

    function testCannotStakeForGenesisValidatorWhenExceedsAllowance() public {
        vm.startPrank(gavin);

        // exceeds allowance
        vm.expectRevert(abi.encodePacked("transfer amount exceeds allowance"));
        _stakeManager.stakeFor(_genesisValidators[0]);

        vm.stopPrank();
    }

    function testCannotStakeForGenesisValidatorWhenMockInvalidStakeManagerCall() public {
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _genesisValidators[0].stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _genesisValidators[0].stakeAmount * 2);

        address validatorAddr = address(uint160(uint256(keccak256(_genesisValidators[0].pubKey))));
        vm.mockCallRevert(
            address(_customChildChainManager),
            abi.encodeWithSelector(
                bytes4(keccak256("onStake(address,address,uint256,uint256,bytes,bytes)")),
                validatorAddr,
                _genesisValidators[0].owner,
                _genesisValidators[0].stakeAmount,
                _genesisValidators[0].commissionRate,
                _genesisValidators[0].pubKey,
                _genesisValidators[0].blsKey
            ),
            abi.encodePacked("ChildChainManager: ONLY_STAKE_MANAGER")
        );
        _revertStakeManagerOnly();
        _stakeManager.stakeFor(_genesisValidators[0]);

        vm.stopPrank();
    }

    function testStakeForGenesisValidatorExpectCallCustomChildChainManager() public {
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _genesisValidators[0].stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _genesisValidators[0].stakeAmount * 2);

        address validatorAddr = address(uint160(uint256(keccak256(_genesisValidators[0].pubKey))));
        vm.expectCall(
            address(_customChildChainManager),
            abi.encodeWithSelector(
                bytes4(keccak256("onStake(address,address,uint256,uint256,bytes,bytes)")),
                validatorAddr,
                _genesisValidators[0].owner,
                _genesisValidators[0].stakeAmount,
                _genesisValidators[0].commissionRate,
                _genesisValidators[0].pubKey,
                _genesisValidators[0].blsKey
            )
        );
        _stakeManager.stakeFor(_genesisValidators[0]);

        vm.stopPrank();
        assertEq(_customChildChainManager.genesisSet().length, _genesisValidators.length);
    }

    // function testStakeForGenesisValidatorExpectCallCustomChildChainManager() public {
    //     assertEq(_customChildChainManager.genesisSet().length, 0);

    //     // mint
    //     _mockToken.mint(gavin, _genesisValidators[0].stakeAmount * 2);

    //     vm.startPrank(gavin);
    //     _mockToken.approve(address(_stakeManager), _genesisValidators[0].stakeAmount * 2);

    //     address validatorAddr = address(uint160(uint256(keccak256(_genesisValidators[0].pubKey))));
    //     // vm.expectCall(
    //     //     address(_customChildChainManager),
    //     //     abi.encodeWithSelector(
    //     //         bytes4(keccak256("onStake(address,address,uint256,uint256,bytes,bytes)")),
    //     //         validatorAddr,
    //     //         _genesisValidators[0].owner,
    //     //         _genesisValidators[0].stakeAmount,
    //     //         _genesisValidators[0].commissionRate,
    //     //         _genesisValidators[0].pubKey,
    //     //         _genesisValidators[0].blsKey
    //     //     )
    //     // );

    //     _stakeManager.stakeFor(_genesisValidators[0]);

    //     vm.stopPrank();
    //     assertEq(_customChildChainManager.genesisSet().length, _genesisValidators.length);
    // }
}
