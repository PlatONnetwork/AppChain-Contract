pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/Context.sol";
import {LogicProxy} from "../../common/LogicProxy.sol";
import {StateSender} from "../StateSender.sol";
import {CheckpointManager} from "../CheckpointManager.sol";
import {ExitHelper} from "../ExitHelper.sol";
import {BLS} from "../../common/BLS.sol";
import {ICheckpointManager} from "../../interfaces/rootchain/ICheckpointManager.sol";
import {IRegistryManager, RegistryInit} from "../../interfaces/rootchain/registry/IRegistryManager.sol";
import {IBLS} from "../../interfaces/common/IBLS.sol";
import {IStateSender} from "../../interfaces/common/IStateSender.sol";

contract RegistryFactory is Context {
    event ChildChainCreated(
        uint256 indexed chainId,
        address stateSender,
        address checkpointManager,
        address exitHelper,
        address childChainManager,
        address stakeManager,
        address depositManager,
        address withdrawHandler,
        address governanceHandler
    );

    IRegistryManager internal _registryManager;

    address internal _exitHelperTemplete;
    address internal _childChainManagerTemplete; // CustomChildChainManager
    address internal _stakeManagerTemplete;
    address internal _depositManagerTemplete;
    address internal _withdrawHandlerTemplete;
    address internal _governanceHandlerTemplete;

    struct InitializeParams {
        address registryManager;
        address exitHelper;
        address childChainManager; // CustomChildChainManager
        address stakeManager;
        address depositManager;
        address withdrawHandler;
        address governanceHandler;
    }

    struct CreateOption {
        uint256 minStake;
        uint256 minDelegate;
        address owner;
        address token;
        address childStakeHandler;
        address childDepositHandler;
        address childWithdrawManager;
        address childGovernanceManager;
        IssuanceOption issuanceOp;
    }

    enum IssuanceOption {
        NONE,
        ONLYL1,
        ONLYL2,
        BOTH
    }

    constructor(InitializeParams memory params) {
        _registryManager = IRegistryManager(params.registryManager);
        _exitHelperTemplete = params.exitHelper;
        _childChainManagerTemplete = params.childChainManager;
        _stakeManagerTemplete = params.stakeManager;
        _depositManagerTemplete = params.depositManager;
        _withdrawHandlerTemplete = params.withdrawHandler;
        _governanceHandlerTemplete = params.governanceHandler;
    }

    // @dev
    // @param option
    // @return
    function createChildchain(
        uint256 childchainId,
        CreateOption calldata option,
        ICheckpointManager.Validator[] calldata genesisValidatorSet
    )
        external
        returns (
            address stateSneder,
            address checkpointManagerAddress,
            address exitHelperAddress,
            address childChainManagerAddress,
            address stakeManagerAddress,
            address depositManagerAddress,
            address withdrawHandlerAddress,
            address governanceHandlerAddress
        )
    {
        require(!(_registryManager.isChildChainId(childchainId)), "chainId already set");
        require(!(_registryManager.tokenizeOf(option.token)), "token already set");

        // deploy managers
        StateSender stateSender = new StateSender();
        CheckpointManager checkpointManager = new CheckpointManager(address(this));
        LogicProxy exitHelperProxy = new LogicProxy(_exitHelperTemplete);
        LogicProxy childChainManagerProxy = new LogicProxy(_childChainManagerTemplete);
        LogicProxy stakeManagerProxy = new LogicProxy(_stakeManagerTemplete);
        IBLS bls = IBLS(address(new BLS()));
        LogicProxy depositManagerProxy;
        LogicProxy withdrawHandlerProxy;
        LogicProxy governanceHandlerProxy = new LogicProxy(_governanceHandlerTemplete);
        if (option.issuanceOp == IssuanceOption.ONLYL1) {
            depositManagerProxy = new LogicProxy(_depositManagerTemplete);
        } else {
            withdrawHandlerProxy = new LogicProxy(_withdrawHandlerTemplete);
        }

        // NOTE: change admin (set msg.sender)
        exitHelperProxy.changeAdmin(_msgSender());
        childChainManagerProxy.changeAdmin(_msgSender());
        stakeManagerProxy.changeAdmin(_msgSender());
        if (address(depositManagerProxy) != address(0)) depositManagerProxy.changeAdmin(_msgSender());
        if (address(withdrawHandlerProxy) != address(0)) withdrawHandlerProxy.changeAdmin(_msgSender());
        if (address(governanceHandlerProxy) != address(0)) governanceHandlerProxy.changeAdmin(_msgSender());

        // initialize proxies
        //
        // initialize checkpointManager
        (bool success, bytes memory returnData) = address(checkpointManager).call{gas: gasleft()}(
            abi.encodeWithSelector(
                CheckpointManager(address(checkpointManager)).initialize.selector,
                bls,
                childchainId,
                genesisValidatorSet
            )
        );
        require(success, string.concat("CheckpointManager initialize failed,", string(returnData)));

        // initialize exitHelperProxy
        (success, returnData) = address(exitHelperProxy).call{gas: gasleft()}(
            abi.encodeWithSelector(ExitHelper(address(exitHelperProxy)).initialize.selector, address(checkpointManager))
        );
        require(success, string.concat("ExitHelper initialize failed,", string(returnData)));

        // initialize CustomChildChainManagerProxy
        (success, returnData) = address(childChainManagerProxy).call{gas: gasleft()}(
            abi.encodeWithSelector(
                // CustomChildChainManager(address(childChainManagerProxy)).initialize.selector,
                bytes4(keccak256("initialize(address,address,address,address,address,address)")),
                option.owner,
                address(stakeManagerProxy),
                address(stateSender),
                option.token,
                option.childStakeHandler,
                address(exitHelperProxy)
            )
        );
        require(success, string.concat("CustomChildChainManager initialize failed,", string(returnData)));

        // initialize StakeManagerProxy
        (success, returnData) = address(stakeManagerProxy).call{gas: gasleft()}(
            abi.encodeWithSelector(
                // StakeManager(address(stakeManagerProxy)).initialize.selector,
                bytes4(keccak256("initialize(address,uint256,uint256)")),
                address(_registryManager),
                option.minStake,
                option.minDelegate
            )
        );
        require(success, string.concat("StakeManager initialize failed,", string(returnData)));

        // initialize DepositManagerProxy
        if (address(depositManagerProxy) != address(0)) {
            (success, returnData) = address(depositManagerProxy).call{gas: gasleft()}(
                abi.encodeWithSelector(
                    // DepositManager(address(depositManagerProxy)).initialize.selector,
                    bytes4(keccak256("initialize(address,address,address,address)")),
                    address(_registryManager),
                    address(stateSender),
                    option.childDepositHandler,
                    address(exitHelperProxy)
                )
            );
            require(success, string.concat("DepositManager initialize failed,", string(returnData)));
        }

        // initialize WithdrawHandler
        if (address(withdrawHandlerProxy) != address(0)) {
            (success, returnData) = address(withdrawHandlerProxy).call{gas: gasleft()}(
                abi.encodeWithSelector(
                    // WithdrawHandler(address(withdrawHandlerProxy)).initialize.selector,
                    bytes4(keccak256("initialize(address,address,address,address)")),
                    address(_registryManager),
                    address(stateSender),
                    option.childWithdrawManager,
                    address(exitHelperProxy)
                )
            );
            require(success, string.concat("WithdrawHandler initialize failed,", string(returnData)));
        }

        // initialize GovernanceHandlerProxy
        if (address(governanceHandlerProxy) != address(0)) {
            (success, returnData) = address(governanceHandlerProxy).call{gas: gasleft()}(
                abi.encodeWithSelector(
                    // GovernanceManager(address(governanceManagerProxy)).initialize.selector,
                    bytes4(keccak256("initialize(address,address)")),
                    option.childGovernanceManager,
                    address(exitHelperProxy)
                )
            );
            require(success, string.concat("GovernanceHandler initialize failed,", string(returnData)));
        }
        require(
            _registryManager.registerChildChain(
                RegistryInit(
                    childchainId,
                    option.token,
                    address(stateSender),
                    address(checkpointManager),
                    address(exitHelperProxy),
                    address(childChainManagerProxy),
                    address(stakeManagerProxy),
                    address(depositManagerProxy),
                    address(withdrawHandlerProxy),
                    address(governanceHandlerProxy)
                )
            ),
            "register childchain failed"
        );

        emit ChildChainCreated(
            childchainId,
            address(stateSender),
            address(checkpointManager),
            address(exitHelperProxy),
            address(childChainManagerProxy),
            address(stakeManagerProxy),
            address(depositManagerProxy),
            address(withdrawHandlerProxy),
            address(governanceHandlerProxy)
        );
        return (
            address(stateSender),
            address(checkpointManager),
            address(exitHelperProxy),
            address(childChainManagerProxy),
            address(stakeManagerProxy),
            address(depositManagerProxy),
            address(withdrawHandlerProxy),
            address(governanceHandlerProxy)
        );
    }
}
