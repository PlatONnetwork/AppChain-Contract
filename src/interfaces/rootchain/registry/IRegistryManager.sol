pragma solidity ^0.8.20;

struct RegistryInit {
    uint256 childChainId;
    address token;
    address stateSender;
    address checkpointManager;
    address exitHelper;
    address childChainManager;
    address stakeManager;
    address depositManager;
    address withdrawHandler;
    address governanceHandler;
}

interface IRegistryManager {
    event RegistryFactorySet(address _factory);

    function isChildChainId(uint256 chainId) external returns (bool);

    function registerChildChain(RegistryInit calldata init) external returns (bool);

    function getStateSender(uint256 id) external view returns (address);

    function getCheckpointManager(uint256 id) external view returns (address);

    function getExitHelper(uint256 id) external view returns (address);

    function getChildChainManager(uint256 id) external view returns (address);

    function getStakeManager(uint256 id) external view returns (address);

    function getDepositManager(uint256 id) external view returns (address);

    function getWithdrawHandler(uint256 id) external view returns (address);

    function idFor(address _contract) external view returns (uint256);

    function tokenOf(uint256 id) external view returns (address);

    function tokenizeOf(address token) external view returns (bool);
}
