pragma solidity 0.8.19;

import {Ownable2StepUpgradeable} from "@openzeppelin-upgradeable/contracts/access/Ownable2StepUpgradeable.sol";
import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {Context} from "@openzeppelin/contracts/utils/Context.sol";
import {RegistryManagerChildData} from "./RegistryManagerChildData.sol";
import {IRegistryManager} from "../../interfaces/rootchain/registry/IRegistryManager.sol";
import {RegistryInit} from "../../interfaces/rootchain/registry/IRegistryManager.sol";

contract RegistryManager is IRegistryManager, Context, Ownable2StepUpgradeable, RegistryManagerChildData {
    address internal _registryFactory;

    modifier onlyOperator() {
        require(_msgSender() == _registryFactory || _msgSender() == owner(), "RegistryManager: INVALID_OPERATOR");
        _;
    }

    function setRegistryFactory(address factory) external onlyOwner {
        _registryFactory = factory;
        emit RegistryFactorySet(factory);
    }

    function registerChildChain(RegistryInit calldata init) external override onlyOperator returns (uint256) {
        return _registerChildChain(init);
    }

    function getStateSender(uint256 id) external view override returns (address) {
        return _stateSenderOf(id);
    }

    function getCheckpointManager(uint256 id) external view override returns (address) {
        return _checkpointManagerOf(id);
    }

    function getChildChainHelper(uint256 id) external view override returns (address) {
        return _childChainHelperOf(id);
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

    function tokenOf(uint256 id) external view virtual returns (IERC20) {
        return _tokenOf(id);
    }

    function tokenizeOf(address token) external view override returns (bool) {
        return _tokenizeOf(token);
    }
}
