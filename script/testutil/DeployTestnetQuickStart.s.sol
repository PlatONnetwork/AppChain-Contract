pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../../src/rootchain/registry/RegistryFactory.sol";
import "../../src/interfaces/rootchain/ICheckpointManager.sol";
import "../../src/interfaces/token/IChildToken.sol";
import "forge-std/StdJson.sol";
import "forge-std/console.sol";

contract DeployTestnetQuickStartScript is Script {
    using stdJson for string;

    struct ValidatorKey {
        address _address;
        bytes blsKey;
        bytes pubKey;
    }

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
            // build validator for checkpoint manager
            _genesisValidators[i] =
                ICheckpointManager.Validator(_genesisValidatorKeys[i]._address, _genesisValidatorKeys[i].blsKey);
        }

        _registryFactory = RegistryFactory(vm.envAddress("REGISTRY_FACTORY"));

        console.log("SETUP: REGISTRY_FACTORY", vm.envAddress("REGISTRY_FACTORY"));
        console.log("SETUP: _registryFactory", address(_registryFactory));

        // console.log("range genesis validator checkpoints -------------------------------------------------");
        // for (uint256 i = 0; i < _genesisValidators.length; i++) {
        //     console.log("SETUP: genesis validator index", i);
        //     console.log("SETUP: genesises address", _genesisValidators[i]._address);
        //     console.log("SETUP: genesises blsKey");
        //     console.logBytes(_genesisValidators[i].blsKey);
        // }
    }

    function run() external {
        // NOTE: check if the limit book for the mint token in the owner account is sufficient.
        IChildToken _token = IChildToken(vm.envAddress("TOKEN"));
        uint256 _minterAllowance = _token.minterAllowance(vm.envAddress("OWNER"));
        require(
            _minterAllowance >= vm.envUint("STAKE_AMOUNT") * _genesisValidators.length,
            "insufficient minterAllowance of owner"
        );

        // create childchain
        uint256 childchainId = vm.envUint("CHILDCHAIN_ID");
        uint256 minStake = vm.envUint("MIN_STAKE");
        uint256 minDelegate = vm.envUint("MIN_DELEGATE");
        address owner = vm.envAddress("OWNER");
        address token = vm.envAddress("TOKEN");
        address childStakeHandler = vm.envAddress("CHILD_STAKE_HANDLER");
        address childDepositHandler = vm.envAddress("CHILD_DEPOSIT_HANDLER");
        address childWithdrawManager = vm.envAddress("CHILD_WITHDRAW_MANAGER");
        RegistryFactory.IssuanceOption issuanceOption =
            RegistryFactory.IssuanceOption(uint8(vm.envUint("ISSUANCE_OPTION")));

        console.log("RUN: start build CreateOption ...");

        RegistryFactory.CreateOption memory option = RegistryFactory.CreateOption(
            minStake,
            minDelegate,
            owner,
            token,
            childStakeHandler,
            childDepositHandler,
            childWithdrawManager,
            issuanceOption
        );

        console.log("RUN: start call createChildchain ...");
        console.log("RUN: _registryFactory", address(_registryFactory));

        vm.startBroadcast();
        (
            address checkpointManager,
            address exitHelper,
            address childChainManager,
            address stakeManager,
            address depositManager,
            address withdrawHandler
        ) = _registryFactory.createChildchain(childchainId, option, _genesisValidators);

        // _registryFactory.createChildchain(option);

        vm.stopBroadcast();

        console.log("RUN: CheckpointManager address:", checkpointManager);
        console.log("RUN: ExitHelper:", exitHelper);
        console.log("RUN: CustomChildChainManager:", childChainManager);
        console.log("RUN: StakeManager address:", stakeManager);
        console.log("RUN: DepositManager address:", depositManager);
        console.log("RUN: WithdrawHandler address:", withdrawHandler);

        // write to result file
        vm.writeLine(
            vm.envString("QUICKSTART_TESTNET_CHILDCHAIN_RESULT_FILE"),
            string(abi.encodePacked("ChildchainId=", vm.toString(childchainId)))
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
    }
}
