pragma solidity ^0.8.20;

import "@openzeppelin-upgradeable/contracts/access/Ownable2StepUpgradeable.sol";
import "../../common/Constant.sol";
import "../../common/MockToken.sol";
import "../../common/MockExitHelper.sol";
import "../../common/MockRegistryFactory.sol";
import "../../common/Types.sol";
import "../../common/ExpectEvent.sol";
import "../../common/ExpectRevert.sol";
import "../../../src/common/LogicProxy.sol";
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
        RegistryManager _registryManagerLogic = new RegistryManager();
        LogicProxy _registryManagerProxy = new LogicProxy(address(_registryManagerLogic));
        _registryManager = RegistryManager(payable(address(_registryManagerProxy)));

        vm.prank(owner);
        _registryManager.initialize(owner, address(_mockRegistryFactory));

        // deploy and initialize stakeManager
        StakeManager _stakeManagerLogic = new StakeManager();
        LogicProxy _stakeManagerProxy = new LogicProxy(address(_stakeManagerLogic));
        _stakeManager = StakeManager(payable(address(_stakeManagerProxy)));

        vm.prank(owner);
        _stakeManager.initialize(address(_registryManager), minStake, minDelegate);

        // deploy and initialize customChildChainManager
        CustomChildChainManager _customChildChainManagerLogic = new CustomChildChainManager();
        LogicProxy _customChildChainManagerProxy = new LogicProxy(address(_customChildChainManagerLogic));
        _customChildChainManager = CustomChildChainManager(payable(address(_customChildChainManagerProxy)));

        vm.prank(owner);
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
                emptyWithdrawManagerAddress,
                emptyGovernanceHandlerAddress
            )
        );

        _extractGenesisValidators();
        _extractStakeValidators();
    }

    function _extractGenesisValidators() internal {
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
            console.log("owner", _genesisValidatorInfos[i].owner);
            console.log("stakeAmount", _genesisValidatorInfos[i].stakeAmount);
            console.log("commissionRate", _genesisValidatorInfos[i].commissionRate);
            console.log("pubKey");
            console.logBytes(_genesisValidatorInfos[i].pubKey);
            console.log("blsKey");
            console.logBytes(_genesisValidatorInfos[i].blsKey);
        }
    }

    function _extractStakeValidators() internal {
        // console.log("start extract stake validators...");

        string memory root = vm.projectRoot();
        string memory stakeValidatorsFile = string.concat(root, "/test/testdata/stakeValidators.json");

        string memory json = vm.readFile(stakeValidatorsFile); // console.log("json", json);
        bytes memory data = vm.parseJson(json);

        ValidatorInfo[] memory _stakeValidatorInfos = abi.decode(data, (ValidatorInfo[]));

        _stakeValidators = new ValidatorStake[](_stakeValidatorInfos.length);

        for (uint256 i = 0; i < _stakeValidatorInfos.length; i++) {
            uint256 stakeAmount = _stakeValidatorInfos[i].stakeAmount;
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

    // for utils

    // for internal

    function _testStakeValidator(uint256 _mintAmount, ValidatorStake memory _stakeInfo) internal {
        vm.startPrank(gavin);
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _mintAmount);

        _mockToken.approve(address(_stakeManager), _mintAmount);
        _stakeManager.stakeFor(_stakeInfo);

        assertEq(_customChildChainManager.genesisSet().length, 1);

        //
        assertEq(
            _customChildChainManager.genesisSet()[0].initialStake,
            _stakeInfo.stakeAmount,
            string.concat(
                "invalid stakeAmount, initialStake:",
                vm.toString(_customChildChainManager.genesisSet()[0].initialStake),
                "expect amount:",
                vm.toString(_stakeInfo.stakeAmount)
            )
        );
        assertEq(
            _customChildChainManager.genesisSet()[0].owner,
            _stakeInfo.owner,
            string.concat(
                "invalid owner, initialOnwer:",
                vm.toString(_customChildChainManager.genesisSet()[0].owner),
                "expect owner:",
                vm.toString(_stakeInfo.owner)
            )
        );

        address validator = address(uint160(uint256(keccak256(_stakeInfo.pubKey))));

        assertEq(
            _customChildChainManager.genesisSet()[0].validator,
            validator,
            string.concat(
                "invalid owner, initialValidator:",
                vm.toString(_customChildChainManager.genesisSet()[0].validator),
                "expect validator:",
                vm.toString(validator)
            )
        );
        vm.stopPrank();
    }

    function _testStakeValidators(uint256 _mintAmount, ValidatorStake[] memory _stakeInfoList) internal {
        vm.startPrank(gavin);
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _mintAmount);

        _mockToken.approve(address(_stakeManager), _mintAmount);
        for (uint256 i = 0; i < _stakeInfoList.length; i++) {
            _stakeManager.stakeFor(_stakeInfoList[i]);
        }

        assertEq(_customChildChainManager.genesisSet().length, _stakeInfoList.length);

        vm.stopPrank();
    }

    function _testCannotStakeValidatorRepeat(ValidatorStake memory _stakeInfo) internal {
        vm.startPrank(gavin);
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _stakeInfo.stakeAmount * 2);

        _mockToken.approve(address(_stakeManager), _stakeInfo.stakeAmount * 2);
        _stakeManager.stakeFor(_stakeInfo);

        assertEq(_customChildChainManager.genesisSet().length, 1);

        // repeat stake
        _revertAlreadyActivateValidator();
        _stakeManager.stakeFor(_stakeInfo);

        vm.stopPrank();
    }

    function _testCannotStakeValidatorWhenFinalizeGenesisOnly(ValidatorStake memory _stakeInfo) internal {
        vm.prank(owner);
        assertEq(_customChildChainManager.genesisSet().length, 0);

        vm.prank(owner);
        // stake genesis on but stake off
        _customChildChainManager.finalizeGenesis();

        // mint
        _mockToken.mint(gavin, _stakeInfo.stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _stakeInfo.stakeAmount * 2);

        // wait for genesis
        _revertWaitForGenesis();
        _stakeManager.stakeFor(_stakeInfo);

        vm.stopPrank();
    }

    function _testCannotStakeValidatorWhenInvalidStakeAmount(ValidatorStake memory _stakeInfo) internal {
        vm.startPrank(gavin);
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _stakeInfo.stakeAmount * 2);

        _mockToken.approve(address(_stakeManager), _stakeInfo.stakeAmount * 2);

        // invalid stakeAmount
        _stakeInfo.stakeAmount = minStake - 1;
        _revertInvalidStakeAmount();
        _stakeManager.stakeFor(_stakeInfo);

        vm.stopPrank();
    }

    function _testCannotStakeValidatorWhenInvalidCommissionRate(ValidatorStake memory _stakeInfo) internal {
        vm.startPrank(gavin);
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _stakeInfo.stakeAmount * 2);

        _mockToken.approve(address(_stakeManager), _stakeInfo.stakeAmount * 2);

        // invalid commissionRate
        _stakeInfo.commissionRate = 101; // 101%
        _revertInvalidCommissionRate();
        _stakeManager.stakeFor(_stakeInfo);

        vm.stopPrank();
    }

    function _testCannotStakeValidatorWhenInvalidECDSAPubKey(ValidatorStake memory _stakeInfo) internal {
        vm.startPrank(gavin);
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _stakeInfo.stakeAmount * 2);

        _mockToken.approve(address(_stakeManager), _stakeInfo.stakeAmount * 2);

        // invalid ecdsa pubkey
        _stakeInfo.pubKey = emptyBytes; // empty bytes
        _revertInvalidECDSAPubkey();
        _stakeManager.stakeFor(_stakeInfo);

        vm.stopPrank();
    }

    function _testCannotStakeValidatorWhenInvalidBLSPubKey(ValidatorStake memory _stakeInfo) internal {
        vm.startPrank(gavin);
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _stakeInfo.stakeAmount * 2);

        _mockToken.approve(address(_stakeManager), _stakeInfo.stakeAmount * 2);

        // invalid bls pubkey
        _stakeInfo.blsKey = emptyBytes; // empty bytes
        _revertInvalidBLSPubkey();
        _stakeManager.stakeFor(_stakeInfo);

        vm.stopPrank();
    }

    function _testCannotStakeValidatorWhenInvalidStakeManager(ValidatorStake memory _stakeInfo) internal {
        StakeManager _stakeManagerLogic = new StakeManager();
        LogicProxy _stakeManagerProxy = new LogicProxy(address(_stakeManagerLogic));
        StakeManager stakeManager = StakeManager(payable(address(_stakeManagerProxy)));

        vm.startPrank(gavin);
        stakeManager.initialize(address(_registryManager), minStake, minDelegate);

        // mint
        _mockToken.mint(gavin, _stakeInfo.stakeAmount * 2);

        _mockToken.approve(address(stakeManager), _stakeInfo.stakeAmount * 2);

        // invalid bls stakeManager
        _revertInvalidContractForRegistryManagerChildData();
        stakeManager.stakeFor(_stakeInfo);

        vm.stopPrank();
    }

    function _testCannotStakeValidatorWhenExceedsAllowance(ValidatorStake memory _stakeInfo) internal {
        vm.startPrank(gavin);

        // exceeds allowance
        vm.expectRevert(abi.encodePacked("transfer amount exceeds allowance"));
        _stakeManager.stakeFor(_stakeInfo);

        vm.stopPrank();
    }

    function _testCannotStakeValidatorWhenMockInvalidStakeManagerCall(ValidatorStake memory _stakeInfo) internal {
        vm.startPrank(gavin);
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _stakeInfo.stakeAmount * 2);

        _mockToken.approve(address(_stakeManager), _stakeInfo.stakeAmount * 2);

        address validatorAddr = address(uint160(uint256(keccak256(_stakeInfo.pubKey))));
        vm.mockCallRevert(
            address(_customChildChainManager),
            abi.encodeWithSelector(
                bytes4(keccak256("onStake(address,address,uint256,uint256,bytes,bytes)")),
                validatorAddr,
                _stakeInfo.owner,
                _stakeInfo.stakeAmount,
                _stakeInfo.commissionRate,
                _stakeInfo.pubKey,
                _stakeInfo.blsKey
            ),
            abi.encodePacked("ChildChainManager: ONLY_STAKE_MANAGER")
        );
        _revertStakeManagerOnly();
        _stakeManager.stakeFor(_stakeInfo);

        vm.stopPrank();
    }

    function _testStakeValidatorExpectCallCustomChildChainManager(ValidatorStake memory _stakeInfo) internal {
        vm.startPrank(gavin);
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // mint
        _mockToken.mint(gavin, _stakeInfo.stakeAmount * 2);

        _mockToken.approve(address(_stakeManager), _stakeInfo.stakeAmount * 2);

        address validatorAddr = address(uint160(uint256(keccak256(_stakeInfo.pubKey))));
        vm.expectCall(
            address(_customChildChainManager),
            abi.encodeWithSelector(
                bytes4(keccak256("onStake(address,address,uint256,uint256,bytes,bytes)")),
                validatorAddr,
                _stakeInfo.owner,
                _stakeInfo.stakeAmount,
                _stakeInfo.commissionRate,
                _stakeInfo.pubKey,
                _stakeInfo.blsKey
            )
        );
        _stakeManager.stakeFor(_stakeInfo);

        vm.stopPrank();
    }

    function _testStakeValidatorExpectEmit(ValidatorStake memory _stakeInfo) internal {
        // mint
        _mockToken.mint(gavin, _stakeInfo.stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _stakeInfo.stakeAmount * 2);

        address validatorAddr = address(uint160(uint256(keccak256(_stakeInfo.pubKey))));

        _expectValidatorRegistered(validatorAddr, _stakeInfo.owner, _stakeInfo.pubKey, _stakeInfo.blsKey);
        _expectStakeAdded(validatorAddr, _stakeInfo.stakeAmount);
        _stakeManager.stakeFor(_stakeInfo);

        vm.stopPrank();
    }

    // for stake genesis validators

    function testStakeForGenesisValidator() public {
        _testStakeValidator(_totalGenesisValidatorStakeAmount, _genesisValidators[0]);
    }

    function testStakeForGenesisValidators() public {
        _testStakeValidators(_totalGenesisValidatorStakeAmount, _genesisValidators);
    }

    function testCannotStakeForGenesisValidatorRepeat() public {
        _testCannotStakeValidatorRepeat(_genesisValidators[0]);
    }

    function testCannotStakeForGenesisValidatorWhenFinalizeGenesisOnly() public {
        _testCannotStakeValidatorWhenFinalizeGenesisOnly(_genesisValidators[0]);
    }

    function testCannotStakeForGenesisValidatorWhenInvalidStakeAmount() public {
        _testCannotStakeValidatorWhenInvalidStakeAmount(_genesisValidators[0]);
    }

    function testCannotStakeForGenesisValidatorWhenInvalidCommissionRate() public {
        _testCannotStakeValidatorWhenInvalidCommissionRate(_genesisValidators[0]);
    }

    function testCannotStakeForGenesisValidatorWhenInvalidECDSAPubKey() public {
        _testCannotStakeValidatorWhenInvalidECDSAPubKey(_genesisValidators[0]);
    }

    function testCannotStakeForGenesisValidatorWhenInvalidBLSPubKey() public {
        _testCannotStakeValidatorWhenInvalidBLSPubKey(_genesisValidators[0]);
    }

    function testCannotStakeForGenesisValidatorWhenInvalidStakeManager() public {
        _testCannotStakeValidatorWhenInvalidStakeManager(_genesisValidators[0]);
    }

    function testCannotStakeForGenesisValidatorWhenExceedsAllowance() public {
        _testCannotStakeValidatorWhenExceedsAllowance(_genesisValidators[0]);
    }

    function testCannotStakeForGenesisValidatorWhenMockInvalidStakeManagerCall() public {
        _testCannotStakeValidatorWhenMockInvalidStakeManagerCall(_genesisValidators[0]);
    }

    function testStakeForGenesisValidatorExpectCallCustomChildChainManager() public {
        _testStakeValidatorExpectCallCustomChildChainManager(_genesisValidators[0]);
    }

    function testStakeForGenesisValidatorExpectEmit() public {
        _testStakeValidatorExpectEmit(_genesisValidators[0]);
    }

    // for stake validators

    function testStakeForValidator() public {
        _testStakeValidator(_totalStakeValidatorStakeAmount, _stakeValidators[0]);
    }

    function testStakeForValidators() public {
        _testStakeValidators(_totalStakeValidatorStakeAmount, _stakeValidators);
    }

    function testCannotStakeForValidatorRepeat() public {
        _testCannotStakeValidatorRepeat(_stakeValidators[0]);
    }

    function testCannotStakeForValidatorWhenFinalizeGenesisOnly() public {
        _testCannotStakeValidatorWhenFinalizeGenesisOnly(_stakeValidators[0]);
    }

    function testCannotStakeForValidatorWhenInvalidStakeAmount() public {
        _testCannotStakeValidatorWhenInvalidStakeAmount(_stakeValidators[0]);
    }

    function testCannotStakeForValidatorWhenInvalidCommissionRate() public {
        _testCannotStakeValidatorWhenInvalidCommissionRate(_stakeValidators[0]);
    }

    function testCannotStakeForValidatorWhenInvalidECDSAPubKey() public {
        _testCannotStakeValidatorWhenInvalidECDSAPubKey(_stakeValidators[0]);
    }

    function testCannotStakeForValidatorWhenInvalidBLSPubKey() public {
        _testCannotStakeValidatorWhenInvalidBLSPubKey(_stakeValidators[0]);
    }

    function testCannotStakeForValidatorWhenInvalidStakeManager() public {
        _testCannotStakeValidatorWhenInvalidStakeManager(_stakeValidators[0]);
    }

    function testCannotStakeForValidatorWhenExceedsAllowance() public {
        _testCannotStakeValidatorWhenExceedsAllowance(_stakeValidators[0]);
    }

    function testCannotStakeForValidatorWhenMockInvalidStakeManagerCall() public {
        _testCannotStakeValidatorWhenMockInvalidStakeManagerCall(_stakeValidators[0]);
    }

    function testStakeForValidatorExpectCallCustomChildChainManager() public {
        _testStakeValidatorExpectCallCustomChildChainManager(_stakeValidators[0]);
    }

    function testStakeForValidatorExpectEmit() public {
        _testStakeValidatorExpectEmit(_stakeValidators[0]);
    }

    function testCannotStakeForValidatorWhenNoEnableStaking() public {
        vm.prank(owner);
        assertEq(_customChildChainManager.genesisSet().length, 0);

        vm.prank(owner);
        // stake genesis on but stake off
        _customChildChainManager.finalizeGenesis();

        // mint
        _mockToken.mint(gavin, _stakeValidators[0].stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _stakeValidators[0].stakeAmount * 2);

        // wait for genesis
        _revertWaitForGenesis();
        _stakeManager.stakeFor(_stakeValidators[0]);

        vm.stopPrank();
    }

    function testStakeForValidatorForSyncState() public {
        vm.startPrank(owner);
        assertEq(_customChildChainManager.genesisSet().length, 0);

        // stake genesis on and stake on
        _expectGenesisFinalized(0);
        _customChildChainManager.finalizeGenesis();
        _expectStakingEnabled();
        _customChildChainManager.enableStaking();
        vm.stopPrank();

        // mint
        _mockToken.mint(gavin, _stakeValidators[0].stakeAmount * 2);

        vm.startPrank(gavin);
        _mockToken.approve(address(_stakeManager), _stakeValidators[0].stakeAmount * 2);

        address validator = address(uint160(uint256(keccak256(_stakeValidators[0].pubKey))));
        bytes memory data = abi.encode(
            STAKE_SIG,
            validator,
            _stakeValidators[0].owner,
            _stakeValidators[0].stakeAmount,
            _stakeValidators[0].commissionRate,
            _stakeValidators[0].blsKey,
            _stakeValidators[0].pubKey
        );
        // expect events
        _expectValidatorRegistered(
            validator, _stakeValidators[0].owner, _stakeValidators[0].pubKey, _stakeValidators[0].blsKey
        );
        _expectStateSynced(_stateSender.counter() + 1, address(_customChildChainManager), childStakeHandler, data);
        _expectStakeAdded(validator, _stakeValidators[0].stakeAmount);
        _stakeManager.stakeFor(_stakeValidators[0]);

        vm.stopPrank();
    }
}
