pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/Context.sol";
import "../proxy/CheckpointManagerProxy.sol";
import "../proxy/ChildChainHelperProxy.sol";
import "../proxy/ChildChainManagerProxy.sol";
import "../proxy/StakeManagerProxy.sol";
import "../proxy/DepositManagerProxy.sol";
import "../StateSender.sol";
import "../ChildChainHelper.sol";
import "../staking/ChildChainManager.sol";
import "../staking/CustomChildChainManager.sol";
import "../staking/StakeManager.sol";
import "./RegistryManager.sol";
import "../../interfaces/rootchain/ICheckpointManager.sol";
import "../../interfaces/rootchain/registry/IRegistryManager.sol";

contract RegistryFactory is Context {
    event ChildChainCreated(
        uint256 indexed chainId,
        address checkpointManager,
        address childChainHelper,
        address childChainManager,
        address stakeManager,
        address depositManager
    );

    RegistryManager internal _registryManager;

    address internal _checkpointManager;
    address internal _childChainHelper;
    address internal _childChainManager; // CustomChildChainManager instanse
    address internal _stakeManager;
    address internal _depositManager;

    struct InitializeParams {
        address registryManager;
        address checkpointManager;
        address childChainHelper;
        address childChainManager;
        address stakeManager;
        address depositManager;
    }

    struct CreateOption {
        address admin;
        address owner;
        address token;
        address childValidatorSet; // validatorSet address on childchain
        string domain;
    }

    constructor(InitializeParams memory params) {
        _registryManager = RegistryManager(params.registryManager);
        _checkpointManager = params.checkpointManager;
        _childChainHelper = params.childChainHelper;
        _childChainManager = params.childChainManager;
        _stakeManager = params.stakeManager;
        _depositManager = params.depositManager;
    }

    // @dev
    // @param option
    // @return
    function create(CreateOption calldata option) public returns (uint256 id) {
        require(!(_registryManager.tokenizeOf(option.token)), "token already set");
        // deploy managers
        StateSender stateSender = new StateSender();
        CheckpointManagerProxy checkpointManagerProxy = new CheckpointManagerProxy(_checkpointManager);
        ChildChainHelperProxy childChainHelperProxy = new ChildChainHelperProxy(_childChainHelper);
        ChildChainManagerProxy childChainManagerProxy = new ChildChainManagerProxy(_childChainManager);
        StakeManagerProxy stakeManagerProxy = new StakeManagerProxy(_stakeManager);
        DepositManagerProxy depositManagerProxy = new DepositManagerProxy(_depositManager);

        // change admin
        checkpointManagerProxy.changeAdmin(option.admin);
        childChainHelperProxy.changeAdmin(option.admin);
        childChainManagerProxy.changeAdmin(option.admin);
        stakeManagerProxy.changeAdmin(option.admin);
        depositManagerProxy.changeAdmin(option.admin);

        // change owner
        // checkpointManagerProxy.transferOwnership(option.owner);
        // childChainHelperProxy.transferOwnership(option.owner);
        CustomChildChainManager(address(childChainManagerProxy)).transferOwnership(option.owner);
        // stakeManagerProxy.transferOwnership(option.owner);
        // depositManagerProxy.transferOwnership(option.owner);

        // initialize proxies
        //
        // @todo initialize CheckpintManagerPorxy
        //
        // initialize ChildChainHelperProxy
        (bool success, bytes memory data) = address(childChainHelperProxy).call{gas: gasleft()}(
            abi.encodeWithSelector(
                ChildChainHelper(address(childChainHelperProxy)).initialize.selector, address(checkpointManagerProxy)
            )
        );
        require(success, string.concat("ChildChainHelper initialize failed: ", string(data)));
        // initialize CustomChildChainManagerProxy
        (success, data) = address(childChainManagerProxy).call{gas: gasleft()}(
            abi.encodeWithSelector(
                CustomChildChainManager(address(childChainManagerProxy)).initialize.selector,
                address(stakeManagerProxy),
                address(stateSender),
                option.token,
                option.childValidatorSet,
                address(childChainHelperProxy),
                option.domain
            )
        );
        require(success, string.concat("ChildChainManager initialize failed: ", string(data)));
        // initialize StakeManagerProxy
        (success, data) = address(stakeManagerProxy).call{gas: gasleft()}(
            abi.encodeWithSelector(
                StakeManager(address(stakeManagerProxy)).initialize.selector, address(_registryManager)
            )
        );
        require(success, string.concat("StakeManager initialize failed: ", string(data)));
        // @todo initialize DepositManagerProxy

        id = _registryManager.registerChildChain(
            RegistryInit(
                option.token,
                address(stateSender),
                address(checkpointManagerProxy),
                address(childChainHelperProxy),
                address(childChainManagerProxy),
                address(stakeManagerProxy),
                address(depositManagerProxy)
            )
        );

        emit ChildChainCreated(
            id,
            address(checkpointManagerProxy),
            address(childChainHelperProxy),
            address(childChainManagerProxy),
            address(stakeManagerProxy),
            address(depositManagerProxy)
        );
        return id;
    }
}
