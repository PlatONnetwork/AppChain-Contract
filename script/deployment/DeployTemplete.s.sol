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

contract DeployTempleteScript is Script {
    function setUp() public {}

    function run() external {
        vm.startBroadcast();

        RegistryManager _registryManager = new RegistryManager();
        LogicProxy _registryManagerProxy = new LogicProxy(address(_registryManager));

        vm.stopBroadcast();

        console.log("RegistryManager implementation address:", address(_registryManager));
        console.log("RegistryManager proxy address:", address(_registryManagerProxy));

        vm.writeLine(
            vm.envString("DEPLOY_TEMPLETE_RESULT_FILE"),
            string(abi.encodePacked("RegistryManagerImplementation=", vm.toString(address(_registryManager))))
        );
        vm.writeLine(
            vm.envString("DEPLOY_TEMPLETE_RESULT_FILE"),
            string(abi.encodePacked("RegistryManagerProxy=", vm.toString(address(_registryManagerProxy))))
        );
    }
}
