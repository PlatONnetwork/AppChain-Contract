pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../../src/rootchain/registry/RegistryFactory.sol";
import "../../src/interfaces/rootchain/ICheckpointManager.sol";
import "./TestnetToken.sol";
import "./ValidatorKey.sol";
import "forge-std/StdJson.sol";
import "forge-std/console.sol";

contract DeployTestnetQuickStartScript is Script {
    using stdJson for string;

    RegistryFactory internal _registryFactory;
    ICheckpointManager.Validator[] internal _genesisValidators;

    function setUp() public {
        string memory root = vm.projectRoot();
        string memory path = string.concat(root, vm.envString("GENESIS_VALIDATORS_KEY_JSON_FILE"));
        string memory json = vm.readFile(path); // console.log("json", json);
        bytes memory keys = vm.parseJson(json);

        ValidatorKey[] memory _genesisValidatorKeys = abi.decode(keys, (ValidatorKey[]));

        //
        _genesisValidators = new ICheckpointManager.Validator[](_genesisValidatorKeys.length);

        //
        for (uint256 i = 0; i < _genesisValidatorKeys.length; i++) {
            // console.log("blsUncompressedKey size:", _genesisValidatorKeys[i].blsUncompressedKey.length);
            // console.logBytes(_genesisValidatorKeys[i].blsUncompressedKey);

            // build validator for checkpoint manager
            _genesisValidators[i] = ICheckpointManager.Validator(
                _genesisValidatorKeys[i]._address, _genesisValidatorKeys[i].blsUncompressedKey
            );
        }

        _registryFactory = RegistryFactory(vm.envAddress("REGISTRY_FACTORY"));

        console.log("SETUP: _registryFactory", address(_registryFactory));
    }

    function run() external {
        // create childchain
        uint256 childchainId = vm.envUint("CHILDCHAIN_ID");
        uint256 minStake = vm.envUint("MIN_STAKE");
        uint256 minDelegate = vm.envUint("MIN_DELEGATE");
        address owner = vm.envAddress("OWNER");
        address childStakeHandler = vm.envAddress("CHILD_STAKE_HANDLER");
        address childDepositHandler = vm.envAddress("CHILD_DEPOSIT_HANDLER");
        address childWithdrawManager = vm.envAddress("CHILD_WITHDRAW_MANAGER");
        address issuanceToken = vm.envOr("ISSUANCE_TOKEN", address(0));
        address governanceManager = vm.envAddress("CHILD_GOVERNANCE_MANAGER");
        RegistryFactory.IssuanceOption issuanceOption =
            RegistryFactory.IssuanceOption(uint8(vm.envUint("ISSUANCE_OPTION")));

        console.log("RUN: start build CreateOption ...");

        vm.startBroadcast();

        // TestnetToken token =
        //     new TestnetToken{salt:  keccak256(abi.encodePacked(childchainId))}("Testnet xUSD", "APPUSD");

        // deploy token
        TestnetToken token = TestnetToken(issuanceToken);
        if (issuanceToken == address(0)) {
            token = new TestnetToken("Testnet xUSD", "APPUSD");
            console.log("new workder");
        }
        console.log("issuance Token:", issuanceToken, address(0));
        console.log("RUN: Token address:", address(token));

        RegistryFactory.CreateOption memory option = RegistryFactory.CreateOption(
            minStake,
            minDelegate,
            owner,
            address(token),
            childStakeHandler,
            childDepositHandler,
            childWithdrawManager,
            governanceManager,
            issuanceOption
        );

        console.log("RUN: start call createChildchain ...");
        console.log("RUN: _registryFactory", address(_registryFactory));

        (
            address stateSender,
            address checkpointManager,
            address exitHelper,
            address childChainManager,
            address stakeManager,
            address depositManager,
            address withdrawHandler,
            address governanceHandler
        ) = _registryFactory.createChildchain(childchainId, option, _genesisValidators);

        // _registryFactory.createChildchain(option);
        vm.stopBroadcast();

        console.log("RUN: StateSender address:", stateSender);
        console.log("RUN: CheckpointManager address:", checkpointManager);
        console.log("RUN: ExitHelper:", exitHelper);
        console.log("RUN: CustomChildChainManager:", childChainManager);
        console.log("RUN: StakeManager address:", stakeManager);
        console.log("RUN: DepositManager address:", depositManager);
        console.log("RUN: WithdrawHandler address:", withdrawHandler);
        console.log("RUN: GovernanceHandler address:", governanceHandler);

        // write to result file
        vm.writeLine(
            vm.envString("QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE"),
            string(abi.encodePacked("RegistryFactory=", vm.toString(address(_registryFactory))))
        );
        vm.writeLine(
            vm.envString("QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE"),
            string(abi.encodePacked("ChildchainId=", vm.toString(childchainId)))
        );
        vm.writeLine(
            vm.envString("QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE"),
            string(abi.encodePacked("StateSender=", vm.toString(stateSender)))
        );
        vm.writeLine(
            vm.envString("QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE"),
            string(abi.encodePacked("CheckpointManager=", vm.toString(checkpointManager)))
        );
        vm.writeLine(
            vm.envString("QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE"),
            string(abi.encodePacked("ExitHelper=", vm.toString(exitHelper)))
        );
        vm.writeLine(
            vm.envString("QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE"),
            string(abi.encodePacked("CustomChildChainManager=", vm.toString(childChainManager)))
        );
        vm.writeLine(
            vm.envString("QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE"),
            string(abi.encodePacked("StakeManager=", vm.toString(stakeManager)))
        );
        vm.writeLine(
            vm.envString("QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE"),
            string(abi.encodePacked("DepositManager=", vm.toString(depositManager)))
        );
        vm.writeLine(
            vm.envString("QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE"),
            string(abi.encodePacked("WithdrawHandler=", vm.toString(withdrawHandler)))
        );
        vm.writeLine(
            vm.envString("QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE"),
            string(abi.encodePacked("GovernanceHandler=", vm.toString(governanceHandler)))
        );
        vm.writeLine(
            vm.envString("QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE"),
            string(abi.encodePacked("Token=", vm.toString(address(token))))
        );
    }
}
