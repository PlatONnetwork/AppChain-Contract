pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/Context.sol";
import {ExitHelperProxy} from "../proxy/ExitHelperProxy.sol";
import {ChildChainManagerProxy} from "../proxy/ChildChainManagerProxy.sol";
import {StakeManagerProxy} from "../proxy/StakeManagerProxy.sol";
import {DepositManagerProxy} from "../proxy/DepositManagerProxy.sol";
import {WithdrawHandlerProxy} from "../proxy/WithdrawHandlerProxy.sol";
import {StateSender} from "../StateSender.sol";
import {CheckpointManager} from "../CheckpointManager.sol";
import {ExitHelper} from "../ExitHelper.sol";
import {ChildChainManager} from "../staking/ChildChainManager.sol";
import {CustomChildChainManager} from "../staking/CustomChildChainManager.sol";
import {StakeManager} from "../staking/StakeManager.sol";
import {DepositManager} from "../deposit/DepositManager.sol";
import {WithdrawHandler} from "../withdraw/WithdrawHandler.sol";
import {RegistryManager} from "./RegistryManager.sol";
import {BLS} from "../../common/BLS.sol";
import {ICheckpointManager} from "../../interfaces/rootchain/ICheckpointManager.sol";
import {IRegistryManager, RegistryInit} from "../../interfaces/rootchain/registry/IRegistryManager.sol";
import {IBLS} from "../../interfaces/common/IBLS.sol";
import {IStateSender} from "../../interfaces/common/IStateSender.sol";

contract RegistryFactory is Context {
    event ChildChainCreated(
        uint256 indexed chainId,
        address checkpointManager,
        address exitHelper,
        address childChainManager,
        address stakeManager,
        address depositManager,
        address withdrawHandler
    );

    RegistryManager internal _registryManager;

    address internal _exitHelperTemplete;
    address internal _childChainManagerTemplete; // CustomChildChainManager instanse
    address internal _stakeManagerTemplete;
    address internal _depositManagerTemplete;
    address internal _withdrawHandlerTemplete;

    struct InitializeParams {
        address registryManager;
        address exitHelper;
        address childChainManager;
        address stakeManager;
        address depositManager;
        address withdrawHandler;
    }

    struct CreateOption {
        uint256 childChainId;
        uint256 minStake;
        uint256 minDelegate;
        address admin;
        address owner;
        address token;
        address checkpointInitializer;
        address childStakeHandler; // validatorSet address on childchain
        address childDepositHandler;
        address childWithdrawManager;
        string domain;
        IssuanceOption issuanceOp;
        ICheckpointManager.Validator[] genesisValidatorSet;
    }

    enum IssuanceOption {
        NONE,
        ONLYL1,
        ONLYL2,
        BOTH
    }

    constructor(InitializeParams memory params) {
        _registryManager = RegistryManager(params.registryManager);
        _exitHelperTemplete = params.exitHelper;
        _childChainManagerTemplete = params.childChainManager;
        _stakeManagerTemplete = params.stakeManager;
        _depositManagerTemplete = params.depositManager;
        _withdrawHandlerTemplete = params.withdrawHandler;
    }

    // @dev
    // @param option
    // @return
    function create(CreateOption calldata option)
        public
        returns (
            address checkpointManager,
            address exitHelper,
            address childChainManager,
            address stakeManager,
            address depositManager,
            address withdrawHandler
        )
    {
        require(!(_registryManager.isChildChainId(option.childChainId)), "chainId already set");
        require(!(_registryManager.tokenizeOf(option.token)), "token already set");
        // deploy managers
        StateSender stateSender = new StateSender();
        CheckpointManager checkpointManager = new CheckpointManager(option.checkpointInitializer);
        ExitHelperProxy exitHelperProxy = new ExitHelperProxy(_exitHelperTemplete);
        ChildChainManagerProxy childChainManagerProxy = new ChildChainManagerProxy(_childChainManagerTemplete);
        StakeManagerProxy stakeManagerProxy = new StakeManagerProxy(_stakeManagerTemplete);
        IBLS bls = IBLS(address(new BLS()));
        DepositManagerProxy depositManagerProxy;
        WithdrawHandlerProxy withdrawHandlerProxy;
        if (option.issuanceOp == IssuanceOption.ONLYL1) {
            depositManagerProxy = new DepositManagerProxy(_depositManagerTemplete);
        } else {
            withdrawHandlerProxy = new WithdrawHandlerProxy(_withdrawHandlerTemplete);
        }

        // change admin
        exitHelperProxy.changeAdmin(option.admin);
        childChainManagerProxy.changeAdmin(option.admin);
        stakeManagerProxy.changeAdmin(option.admin);
        if (address(depositManagerProxy) != address(0)) depositManagerProxy.changeAdmin(option.admin);
        if (address(withdrawHandlerProxy) != address(0)) withdrawHandlerProxy.changeAdmin(option.admin);

        // change owner
        // checkpointManager.transferOwnership(option.owner);
        // exitHelperProxy.transferOwnership(option.owner);
        CustomChildChainManager(address(childChainManagerProxy)).transferOwnership(option.owner);
        // stakeManagerProxy.transferOwnership(option.owner);
        // depositManagerProxy.transferOwnership(option.owner);
        // withdrawHandlerProxy.transferOwnership(option.owner);

        require(
            _registryManager.registerChildChain(
                RegistryInit(
                    option.childChainId,
                    option.token,
                    address(stateSender),
                    address(checkpointManager),
                    address(exitHelperProxy),
                    address(childChainManagerProxy),
                    address(stakeManagerProxy),
                    address(depositManagerProxy),
                    address(withdrawHandlerProxy)
                )
            ),
            "register childChain failed"
        );

        // initialize proxies
        //
        // initialize checkpointManager
        (bool success, bytes memory data) = address(checkpointManager).call{gas: gasleft()}(
            abi.encodeWithSelector(
                CheckpointManager(address(checkpointManager)).initialize.selector,
                bls,
                option.childChainId,
                option.genesisValidatorSet
            )
        );
        require(success, string.concat("CheckpointManager initialize failed: ", string(data)));
        // initialize exitHelperProxy
        (success, data) = address(exitHelperProxy).call{gas: gasleft()}(
            abi.encodeWithSelector(ExitHelper(address(exitHelperProxy)).initialize.selector, address(checkpointManager))
        );
        require(success, string.concat("ExitHelper initialize failed: ", string(data)));
        // initialize CustomChildChainManagerProxy
        (success, data) = address(childChainManagerProxy).call{gas: gasleft()}(
            abi.encodeWithSelector(
                CustomChildChainManager(address(childChainManagerProxy)).initialize.selector,
                address(stakeManagerProxy),
                address(stateSender),
                option.token,
                option.childStakeHandler,
                address(exitHelperProxy),
                option.domain
            )
        );
        require(success, string.concat("ChildChainManager initialize failed: ", string(data)));
        // initialize StakeManagerProxy
        (success, data) = address(stakeManagerProxy).call{gas: gasleft()}(
            abi.encodeWithSelector(
                StakeManager(address(stakeManagerProxy)).initialize.selector,
                address(_registryManager),
                option.minStake,
                option.minDelegate
            )
        );
        require(success, string.concat("StakeManager initialize failed: ", string(data)));
        // initialize DepositManagerProxy
        (success, data) = address(depositManagerProxy).call{gas: gasleft()}(
            abi.encodeWithSelector(
                DepositManager(address(depositManagerProxy)).initialize.selector,
                address(_registryManager),
                address(stateSender),
                option.childDepositHandler,
                address(exitHelperProxy)
            )
        );
        require(success, string.concat("DepositManager initialize failed: ", string(data)));
        // initialize WithdrawHandler
        (success, data) = address(withdrawHandlerProxy).call{gas: gasleft()}(
            abi.encodeWithSelector(
                WithdrawHandler(address(withdrawHandlerProxy)).initialize.selector,
                address(_registryManager),
                address(stateSender),
                option.childWithdrawManager,
                address(exitHelperProxy)
            )
        );
        require(success, string.concat("DepositManager initialize failed: ", string(data)));

        emit ChildChainCreated(
            option.childChainId,
            address(checkpointManager),
            address(exitHelperProxy),
            address(childChainManagerProxy),
            address(stakeManagerProxy),
            address(depositManagerProxy),
            address(withdrawHandlerProxy)
        );
        return (
            address(checkpointManager),
            address(exitHelperProxy),
            address(childChainManagerProxy),
            address(stakeManagerProxy),
            address(depositManagerProxy),
            address(withdrawHandlerProxy)
        );
    }
}
