pragma solidity 0.8.19;

import {Context} from "@openzeppelin/contracts/utils/Context.sol";
import {CheckpointManagerProxy} from "../proxy/CheckpointManagerProxy.sol";
import {ChildChainHelperProxy} from "../proxy/ChildChainHelperProxy.sol";
import {ChildChainManagerProxy} from "../proxy/ChildChainManagerProxy.sol";
import {StakeManagerProxy} from "../proxy/StakeManagerProxy.sol";
import {DepositManagerProxy} from "../proxy/DepositManagerProxy.sol";
import {StateSender} from "../StateSender.sol";
import {ChildChainHelper} from "../ChildChainHelper.sol";
import {ChildChainManager} from "../staking/ChildChainManager.sol";
import {CustomChildChainManager} from "../staking/CustomChildChainManager.sol";
import {StakeManager} from "../staking/StakeManager.sol";
import {RegistryManager} from "./RegistryManager.sol";
import {ICheckpointManager} from "../../interfaces/rootchain/ICheckpointManager.sol";
import {RegistryInit} from "../../interfaces/rootchain/registry/IRegistryManager.sol";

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
    address internal _validatorShare;
    address internal _validatorShareFactory;

    address internal _checkpointManager;
    address internal _childChainHelper;
    address internal _childChainManager; // CustomChildChainManager instanse
    address internal _stakeManager;
    address internal _depositManager;

    struct InitializeParams {
        address registryManager;
        address validatorShare;
        address validatorShareFactory;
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
        string newDomain;
    }

    constructor(InitializeParams calldata params) {
        _registryManager = RegistryManager(params.registryManager);
        _validatorShare = params.validatorShare;
        _validatorShareFactory = params.validatorShareFactory;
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
        checkpointManagerProxy.transferOwnership(option.owner);
        childChainHelperProxy.transferOwnership(option.owner);
        childChainManagerProxy.transferOwnership(option.owner);
        stakeManagerProxy.transferOwnership(option.owner);
        depositManagerProxy.transferOwnership(option.owner);

        // initialize proxies
        //
        // @todo initialize CheckpintManagerPorxy
        //
        // initialize ChildChainHelperProxy
        (bool success, bytes memory data) = address(childChainHelperProxy).call.gas(gasleft())(
            abi.encodeWithSelector(
                ChildChainHelper(address(childChainHelperProxy)).initialize.selector, address(checkpointManagerProxy)
            )
        );
        require(success, string(data));
        // initialize CustomChildChainManagerProxy
        (success, data) = address(childChainManagerProxy).call.gas(gasleft())(
            abi.encodeWithSelector(
                CustomChildChainManager(address(childChainManagerProxy)).initialize.selector,
                address(stakeManagerProxy),
                address(stateSender),
                option.token,
                option.childValidatorSet,
                address(childChainHelperProxy),
                option.newDomain
            )
        );
        require(success, string(data));
        // initialize StakeManagerProxy
        (success, data) = address(stakeManagerProxy).call.gas(gasleft())(
            abi.encodeWithSelector(
                StakeManager(address(stakeManagerProxy)).initialize.selector, _validatorShare, _validatorShareFactory
            )
        );
        require(success, string(data));
        // @todo initialize DepositManagerProxy

        id = _registryManager.registerChildChain(
            RegistryInit(
                token,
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
