pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../../src/common/LogicProxy.sol";
import "../../src/rootchain/registry/RegistryFactory.sol";
import "../../src/rootchain/registry/RegistryManager.sol";
import "../../src/rootchain/ExitHelper.sol";
import "../../src/rootchain/staking/CustomChildChainManager.sol";
import "../../src/rootchain/staking/StakeManager.sol";
import "../../src/rootchain/deposit/DepositManager.sol";
import "../../src/rootchain/withdraw/WithdrawHandler.sol"; // @todo ### Not yet enabled !!! ###
import "forge-std/console.sol";
import "../../src/rootchain/gov/GovernanceHandler.sol";

contract InitializeTempleteScript is Script {
    RegistryManager internal _registryManager;

    function setUp() public {
        _registryManager = RegistryManager(address(vm.envAddress("REGISTRY_MANAGER_PROXY")));
    }

    function run() external {
        vm.startBroadcast();

        // deploy some templete contracts
        ExitHelper _exitHelper = new ExitHelper();
        CustomChildChainManager _customChildChainManager = new CustomChildChainManager();
        StakeManager _stakeManager = new StakeManager();
        DepositManager _depositManager = new DepositManager();
        WithdrawHandler _withdrawHandler = new WithdrawHandler();
        GovernanceHandler _governanceHandler = new GovernanceHandler();
        // build RegistryFactory.InitializeParams

        RegistryFactory.InitializeParams memory initParams = RegistryFactory.InitializeParams(
            address(_registryManager),
            address(_exitHelper),
            address(_customChildChainManager),
            address(_stakeManager),
            address(_depositManager),
            address(_withdrawHandler),
            address(_governanceHandler)
        );

        // deploy RegistryFactory
        RegistryFactory _registryFactory = new RegistryFactory(initParams);

        // initialize RegistryManager Proxy
        _registryManager.initialize(msg.sender, address(_registryFactory));

        vm.stopBroadcast();

        console.log("RegistryFactory address:", address(_registryFactory));
        console.log("ExitHelper address:", address(_exitHelper));
        console.log("CustomChildChainManager address:", address(_customChildChainManager));
        console.log("StakeManager address:", address(_stakeManager));
        console.log("DepositManager address:", address(_depositManager));
        console.log("WithdrawHandler address:", address(_withdrawHandler));
        console.log("GovernanceHandler address:", address(_governanceHandler));

        // write to result file
        vm.writeLine(
            vm.envString("DEPLOY_TEMPLETE_RESULT_FILE"),
            string(abi.encodePacked("RegistryManagerOwner=", vm.toString(address(msg.sender))))
        );
        vm.writeLine(
            vm.envString("DEPLOY_TEMPLETE_RESULT_FILE"),
            string(abi.encodePacked("RegistryFactory=", vm.toString(address(_registryFactory))))
        );
        vm.writeLine(
            vm.envString("DEPLOY_TEMPLETE_RESULT_FILE"),
            string(abi.encodePacked("ExitHelper=", vm.toString(address(_exitHelper))))
        );
        vm.writeLine(
            vm.envString("DEPLOY_TEMPLETE_RESULT_FILE"),
            string(abi.encodePacked("CustomChildChainManager=", vm.toString(address(_customChildChainManager))))
        );
        vm.writeLine(
            vm.envString("DEPLOY_TEMPLETE_RESULT_FILE"),
            string(abi.encodePacked("StakeManager=", vm.toString(address(_stakeManager))))
        );
        vm.writeLine(
            vm.envString("DEPLOY_TEMPLETE_RESULT_FILE"),
            string(abi.encodePacked("DepositManager=", vm.toString(address(_depositManager))))
        );
        vm.writeLine(
            vm.envString("DEPLOY_TEMPLETE_RESULT_FILE"),
            string(abi.encodePacked("WithdrawHandler=", vm.toString(address(_withdrawHandler))))
        );
        vm.writeLine(
            vm.envString("DEPLOY_TEMPLETE_RESULT_FILE"),
            string(abi.encodePacked("GovernanceHandler=", vm.toString(address(_governanceHandler))))
        );
    }
}
