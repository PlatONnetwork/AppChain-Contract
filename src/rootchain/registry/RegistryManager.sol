pragma solidity ^0.8.20;

import "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import "@openzeppelin-upgradeable/contracts/access/OwnableUpgradeable.sol";
import "@openzeppelin/contracts/utils/Context.sol";
import "@openzeppelin/contracts/utils/Address.sol";
import "./RegistryManagerChildData.sol";
import "../../interfaces/rootchain/registry/IRegistryManager.sol";
import "../../interfaces/rootchain/registry/IRegistryManager.sol";

contract RegistryManager is Initializable, OwnableUpgradeable, IRegistryManager, RegistryManagerChildData {
    address internal _registryFactory;

    modifier onlyOperator() {
        require(_msgSender() == _registryFactory || _msgSender() == owner(), "RegistryManager: INVALID_OPERATOR");
        _;
    }

    constructor() {
        _disableInitializers(); // To prevent the implementation contract from being used.
    }

    function initialize(address newOwner, address factory) public initializer {
        require(newOwner != address(0), "RegistryManager: INVALID_OWNER");
        require(factory != address(0) && Address.isContract(factory), "RegistryManager: INVALID_REGISTRY_FACTORY");
        _transferOwnership(newOwner);
        _registryFactory = factory;
        emit RegistryFactorySet(factory);
    }

    function setRegistryFactory(address factory) external onlyOwner {
        _registryFactory = factory;
        emit RegistryFactorySet(factory);
    }

    function isChildChainId(uint256 chainId) external returns (bool) {
        return _isChildChainId(chainId);
    }

    function registerChildChain(RegistryInit calldata init) external override onlyOperator returns (bool) {
        return _registerChildChain(init);
    }

    function getStateSender(uint256 id) external view override returns (address) {
        return _stateSenderOf(id);
    }

    function getCheckpointManager(uint256 id) external view override returns (address) {
        return _checkpointManagerOf(id);
    }

    function getExitHelper(uint256 id) external view override returns (address) {
        return _exitHelperOf(id);
    }

    function getChildChainManager(uint256 id) external view override returns (address) {
        return _childChainManagerOf(id);
    }

    function getStakeManager(uint256 id) external view override returns (address) {
        return _stakeManagerOf(id);
    }

    function getDepositManager(uint256 id) external view override returns (address) {
        return _depositManagerOf(id);
    }

    function getWithdrawHandler(uint256 id) external view returns (address) {
        return _withdrawHandlerOf(id);
    }

    function getGovernanceManager(uint256 id) external view returns (address) {
        return _governanceManagerOf(id);
    }

    function idFor(address _contract) external view override returns (uint256 id) {
        return _idFor(_contract);
    }

    function tokenOf(uint256 id) external view override returns (address) {
        return _tokenOf(id);
    }

    function tokenizeOf(address token) external view override returns (bool) {
        return _tokenizeOf(token);
    }
}
