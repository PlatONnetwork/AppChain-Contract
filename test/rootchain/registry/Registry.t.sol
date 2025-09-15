pragma solidity ^0.8.20;

import "forge-std/Test.sol";
import "forge-std/console.sol";
import "../../../src/common/LogicProxy.sol";
import "../../../src/rootchain/registry/RegistryFactory.sol";
import "../../../src/rootchain/ExitHelper.sol";
import "../../../src/rootchain/staking/CustomChildChainManager.sol";
import "../../../src/rootchain/staking/StakeManager.sol";
import "../../../src/rootchain/deposit/DepositManager.sol";
import "../../../src/rootchain/withdraw/WithdrawHandler.sol";
import "../../../src/rootchain/gov/GovernanceHandler.sol";
import "../../common/Constant.sol";

contract RegistryTest is Constant, Test {
    RegistryFactory internal _registryFactory;
    RegistryManager internal _registryManager;

    function setUp() public {
        vm.startPrank(admin);
        RegistryManager _registryManagerImpl = new RegistryManager();
        LogicProxy _registryManagerProxy = new LogicProxy(address(_registryManagerImpl));
        _registryManager = RegistryManager(address(_registryManagerProxy));
        ExitHelper _exitHelper = new ExitHelper();
        CustomChildChainManager _customChildChainManager = new CustomChildChainManager();
        StakeManager _stakeManager = new StakeManager();
        DepositManager _depositManager = new DepositManager();
        WithdrawHandler _withdrawHandler = new WithdrawHandler();
        GovernanceHandler _governanceHandler = new GovernanceHandler();

        vm.stopPrank();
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
        _registryFactory = new RegistryFactory(initParams);

        _registryManager.initialize(address(this), address(_registryFactory));
    }

    function testCreateChildchain() public {
        ICheckpointManager.Validator[] memory _genesisValidators = new ICheckpointManager.Validator[](1);
        bytes memory blsKeyBytes0 = abi.encodePacked(
            hex"09cf51f5816625ccdae5e5fdf1af8005d78b7af4e38d7bbb8f92d60a09453b8cdb1882259e0b5ed089a92d925e6391580651d4843610318820f613b7c9c3715eec66d30ad85208e9035a779a9e30126040a272151976169afa0182d787f49cb3"
        );
        _genesisValidators[0] =
            ICheckpointManager.Validator(address(0x81a48Ba80E6C23A85427890d893e53013d0eB31a), blsKeyBytes0);

        RegistryFactory.IssuanceOption issuanceOption = RegistryFactory.IssuanceOption(uint8(1));

        console.log("start build CreateOption ...");

        RegistryFactory.CreateOption memory option = RegistryFactory.CreateOption(
            1000,
            10,
            address(0x62953f9213f899f2A51680C2fBB4282a2591bfc8),
            address(0x327C4148AE064148Fe05cab0843dE866a15EbCC1),
            childStakeHandler,
            childDepositHandler,
            childWithdrawManager,
            childGovernanceManager,
            issuanceOption
        );
        // _registryFactory.createChildchain(option);

        (
            address stateSender,
            address checkpointManager,
            address exitHelper,
            address childChainManager,
            address stakeManager,
            address depositManager,
            address withdrawHandler,
            address governanceHandler
        ) = _registryFactory.createChildchain(12306, option, _genesisValidators);

        console.log("StateSender address:", stateSender);
        console.log("CheckpointManager address:", checkpointManager);
        console.log("ExitHelper:", exitHelper);
        console.log("CustomChildChainManager:", childChainManager);
        console.log("StakeManager address:", stakeManager);
        console.log("DepositManager address:", depositManager);
        console.log("WithdrawHandler address:", withdrawHandler);
        console.log("GovernanceHandler address:", governanceHandler);
    }
}
