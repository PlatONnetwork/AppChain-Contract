pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/Context.sol";
import "../proxy/CheckpointManagerProxy.sol";
import "../proxy/ChildChainHelperProxy.sol";
import "../proxy/ChildChainManagerProxy.sol";
import "../proxy/StakeManagerProxy.sol";
import "../proxy/DepositManagerProxy.sol";
import "../proxy/WithdrawHandlerProxy.sol";
import "../StateSender.sol";
import "../CheckpointManager.sol";
import "../ChildChainHelper.sol";
import "../staking/ChildChainManager.sol";
import "../staking/CustomChildChainManager.sol";
import "../staking/StakeManager.sol";
import "../deposit/DepositManager.sol";
import "../withdraw/WithdrawHandler.sol";
import "./RegistryManager.sol";
import "../../common/BLS.sol";
import "../../interfaces/rootchain/registry/IRegistryManager.sol";
import "../../interfaces/common/IBLS.sol";
import "../../interfaces/common/IStateSender.sol";

contract RegistryFactory is Context {
    event ChildChainCreated(
        uint256 indexed chainId,
        address checkpointManager,
        address childChainHelper,
        address childChainManager,
        address stakeManager,
        address depositManager,
        address withdrawHandler
    );

    RegistryManager internal _registryManager;

    address internal _checkpointManagerTemplete;
    address internal _childChainHelperTemplete;
    address internal _childChainManagerTemplete; // CustomChildChainManager instanse
    address internal _stakeManagerTemplete;
    address internal _depositManagerTemplete;
    address internal _withdrawHandlerTemplete;

    struct InitializeParams {
        address registryManager;
        address checkpointManager;
        address childChainHelper;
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
        address childStakeHandler; // validatorSet address on childchain
        address childDepositHandler;
        address childWithdrawManager;
        string domain;
        IssuanceOption issuanceOp;
        ICheckpointManager.Validator[] genesisValidatorSet;
    }

    enum IssuanceOption {
        NONE,
        ONLY_L1,
        ONLY_L2,
        BOTH
    }

    constructor(InitializeParams memory params) {
        _registryManager = RegistryManager(params.registryManager);
        _checkpointManagerTemplete = params.checkpointManager;
        _childChainHelperTemplete = params.childChainHelper;
        _childChainManagerTemplete = params.childChainManager;
        _stakeManagerTemplete = params.stakeManager;
        _depositManagerTemplete = params.depositManager;
        _withdrawHandlerTemplete = params.withdrawHandler;
    }

    // @dev
    // @param option
    // @return
    function create(CreateOption calldata option) public returns (uint256 id) {
        require(!(_registryManager.isChildChainId(option.childChainId)), "chainId already set");
        require(!(_registryManager.tokenizeOf(option.token)), "token already set");
        // deploy managers
        StateSender stateSender = new StateSender();
        CheckpointManagerProxy checkpointManagerProxy = new CheckpointManagerProxy(_checkpointManagerTemplete);
        ChildChainHelperProxy childChainHelperProxy = new ChildChainHelperProxy(_childChainHelperTemplete);
        ChildChainManagerProxy childChainManagerProxy = new ChildChainManagerProxy(_childChainManagerTemplete);
        StakeManagerProxy stakeManagerProxy = new StakeManagerProxy(_stakeManagerTemplete);
        IBLS bls = IBLS(address(new BLS()));
        DepositManagerProxy depositManagerProxy;
        WithdrawHandlerProxy withdrawHandlerProxy;
        if (option.issuanceOp == IssuanceOption.ONLY_L1) {
            depositManagerProxy = new DepositManagerProxy(_depositManagerTemplete);
        } else {
            withdrawHandlerProxy = new WithdrawHandlerProxy(_withdrawHandlerTemplete);
        }

        // change admin
        checkpointManagerProxy.changeAdmin(option.admin);
        childChainHelperProxy.changeAdmin(option.admin);
        childChainManagerProxy.changeAdmin(option.admin);
        stakeManagerProxy.changeAdmin(option.admin);
        if (address(depositManagerProxy) != address(0)) depositManagerProxy.changeAdmin(option.admin);
        if (address(withdrawHandlerProxy) != address(0)) withdrawHandlerProxy.changeAdmin(option.admin);

        // change owner
        // checkpointManagerProxy.transferOwnership(option.owner);
        // childChainHelperProxy.transferOwnership(option.owner);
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
                    address(checkpointManagerProxy),
                    address(childChainHelperProxy),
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
        // initialize checkpointManagerProxy
        (bool success, bytes memory data) = address(checkpointManagerProxy).call{gas: gasleft()}(
            abi.encodeWithSelector(
                CheckpointManager(address(checkpointManagerProxy)).initialize.selector,
                bls,
                id,
                option.genesisValidatorSet
            )
        );
        require(success, string.concat("CheckpointManager initialize failed: ", string(data)));
        // initialize ChildChainHelperProxy
        (success, data) = address(childChainHelperProxy).call{gas: gasleft()}(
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
                option.childStakeHandler,
                address(childChainHelperProxy),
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
                address(childChainHelperProxy)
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
                address(childChainHelperProxy)
            )
        );
        require(success, string.concat("DepositManager initialize failed: ", string(data)));

        emit ChildChainCreated(
            id,
            address(checkpointManagerProxy),
            address(childChainHelperProxy),
            address(childChainManagerProxy),
            address(stakeManagerProxy),
            address(depositManagerProxy),
            address(withdrawHandlerProxy)
        );
        return id;
    }
}
