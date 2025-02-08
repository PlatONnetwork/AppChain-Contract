pragma solidity ^0.8.20;

import {RegistryInit} from "../../interfaces/rootchain/registry/IRegistryManager.sol";

/**
 * @title RegistryManagerChildData
 * @notice Holds data to allow look-up between child chain manager contract address and child chain id.
 * Note It is upgradeable.
 */
abstract contract RegistryManagerChildData {
    bytes32 private constant _STATE_SENDER = keccak256("stateSender");
    bytes32 private constant _CHECKPOINT_MANAGER = keccak256("checkpointManager");
    bytes32 private constant _EXIT_HELPER = keccak256("exitHelper");
    bytes32 private constant _CHILD_CHAIN_MANAGER = keccak256("childChainManager");
    bytes32 private constant _STAKE_MANAGER = keccak256("stakeManager");
    bytes32 private constant _DEPOSIT_MANAGER = keccak256("depositManager");
    bytes32 private constant _WITHDRAW_HANDLER = keccak256("withdrawHandler");
    bytes32 private constant _GOVERNANCE_MANAGER = keccak256("governanceManager");
    event ContractAdded(bytes32 indexed key, uint256 id, address _contract);

    // Highest child chain id allocated thus far. Child chain id 0x00 is an invalid id.
    // uint256 internal _counter;
    mapping(uint256 => bool) internal _childChainIds;
    // KEY => child chain id => contract address
    mapping(bytes32 => mapping(uint256 => address)) internal _contracts;
    // child chain contract address to child chain id.
    mapping(address => uint256) internal _ids;
    // child chain contract address to contract role.
    mapping(address => bytes32) _roles;
    // child chain id => child chain token
    mapping(uint256 => address) internal _tokens;
    // token => bool
    mapping(address => bool) internal _tokenize;

    /**
     * @notice Register a child chain manager contract and allocate a child chain id.
     * @param init Child chain contract init params.
     */
    function _registerChildChain(RegistryInit memory init) internal returns (bool) {
        require(!_isChildChainId(init.childChainId), "RegistryManagerChildData: INVALID_CHILD_CHAIN_ID");
        require(init.token != address(0), "RegistryManagerChildData: INVALID_TOKEN_ADDRESS");

        _childChainIds[init.childChainId] = true;
        _tokenize[init.token] = true;
        _tokens[init.childChainId] = init.token;
        _setChildChainContract(_STATE_SENDER, init.childChainId, init.stateSender);
        _setChildChainContract(_CHECKPOINT_MANAGER, init.childChainId, init.checkpointManager);
        _setChildChainContract(_EXIT_HELPER, init.childChainId, init.exitHelper);
        _setChildChainContract(_CHILD_CHAIN_MANAGER, init.childChainId, init.childChainManager);
        _setChildChainContract(_STAKE_MANAGER, init.childChainId, init.stakeManager);
        _setChildChainContract(_DEPOSIT_MANAGER, init.childChainId, init.depositManager);
        _setChildChainContract(_GOVERNANCE_MANAGER, init.childChainId, init.governanceHandler);
        return true;
    }

    function _isChildChainId(uint256 chainId) internal returns (bool) {
        return _childChainIds[chainId];
    }

    function _setChildChainContract(bytes32 _key, uint256 _id, address _address) internal {
        _contracts[_key][_id] = _address;
        _ids[_address] = _id;
        _roles[_address] = _key;

        emit ContractAdded(_key, _id, _address);
    }

    /**
     * @notice Get the state sender that corresponds to a child chain id.
     * @param id Child chain id.
     * @return sender State sender contract address.
     */
    function _stateSenderOf(uint256 id) internal view returns (address sender) {
        sender = _contracts[_STATE_SENDER][id];
        require(sender != address(0), "RegistryManagerChildData: INVALID_CHILD_CHAIN_ID");
    }

    /**
     * @notice Get the checkpoint manager that corresponds to a child chain id.
     * @param id Child chain id.
     * @return manager Child chain manager contract address.
     */
    function _checkpointManagerOf(uint256 id) internal view returns (address manager) {
        manager = _contracts[_CHECKPOINT_MANAGER][id];
        require(manager != address(0), "RegistryManagerChildData: INVALID_CHILD_CHAIN_ID");
    }

    /**
     * @notice Get the exit helper that corresponds to a child chain id.
     * @param id Child chain id.
     * @return helper Exit helper contract address.
     */
    function _exitHelperOf(uint256 id) internal view returns (address helper) {
        helper = _contracts[_EXIT_HELPER][id];
        require(helper != address(0), "RegistryManagerChildData: INVALID_CHILD_CHAIN_ID");
    }

    /**
     * @notice Get the child chain manager that corresponds to a child chain id.
     * @param id Child chain id.
     * @return manager Child chain manager contract address.
     */
    function _childChainManagerOf(uint256 id) internal view returns (address manager) {
        manager = _contracts[_CHILD_CHAIN_MANAGER][id];
        require(manager != address(0), "RegistryManagerChildData: INVALID_CHILD_CHAIN_ID");
    }

    /**
     * @notice Get the staking manager that corresponds to a child chain id.
     * @param id Child chain id.
     * @return manager Staking manager contract address.
     */
    function _stakeManagerOf(uint256 id) internal view returns (address manager) {
        manager = _contracts[_STAKE_MANAGER][id];
        require(manager != address(0), "RegistryManagerChildData: INVALID_CHILD_CHAIN_ID");
    }

    /**
     * @notice Get the deposit manager that corresponds to a child chain id.
     * @param id Child chain id.
     * @return manager Deposit manager contract address.
     */
    function _depositManagerOf(uint256 id) internal view returns (address manager) {
        manager = _contracts[_DEPOSIT_MANAGER][id];
        require(manager != address(0), "RegistryManagerChildData: INVALID_CHILD_CHAIN_ID");
    }

    /**
     * @notice Get the withdraw handler that corresponds to a child chain id.
     * @param id Child chain id.
     * @return handler Withdraw handler contract address.
     */
    function _withdrawHandlerOf(uint256 id) internal view returns (address handler) {
        handler = _contracts[_WITHDRAW_HANDLER][id];
        require(handler != address(0), "RegistryManagerChildData: INVALID_CHILD_CHAIN_ID");
    }

    /**
     * @notice Get the governance manager that corresponds to a child chain id.
     * @param id Child chain id.
     * @return manager Governance manager contract address.
     */
    function _governanceManagerOf(uint256 id) internal view returns (address manager) {
        manager = _contracts[_GOVERNANCE_MANAGER][id];
        require(manager != address(0), "RegistryManagerChildData: INVALID_CHILD_CHAIN_ID");
    }

    /**
     * @notice Get the child chain id that corresponds to a child chain manager contract.
     * @param _contract Child chain contract address.
     * @return id Child chain id.
     */
    function _idFor(address _contract) internal view returns (uint256 id) {
        id = _ids[_contract];
        require(id != 0, "RegistryManagerChildData: INVALID_CONTRACT");
    }

    function _tokenOf(uint256 id) internal view returns (address token) {
        token = _tokens[id];
        require(address(token) != address(0), "RegistryManagerChildData: INVALID_CHILD_CHAIN_ID");
    }

    function _tokenizeOf(address token) internal view returns (bool) {
        return _tokenize[token];
    }

    // Storage gap
    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
