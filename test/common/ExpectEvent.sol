pragma solidity ^0.8.20;

import "./Events.sol";
import "forge-std/Test.sol";

contract ExpectEvent is Test {
    // for Initializable
    function _expectInitialized(uint8 version) internal {
        vm.expectEmit(false, false, false, false);
        emit Initialized(version);
    }

    // for OwnableUpgradeable
    function _expectOwnershipTransferred(address previousOwner, address newOwner) internal {
        vm.expectEmit(true, true, false, false);
        emit OwnershipTransferred(previousOwner, newOwner);
    }

    // for StakeManager
    function _expectStakeAdded(address validator, uint256 amount) internal {
        vm.expectEmit(true, false, false, false);
        emit StakeAdded(validator, amount);
    }

    function _expectStakeRemoved(address validator, uint256 amount) internal {
        vm.expectEmit(true, false, false, false);
        emit StakeRemoved(validator, amount);
    }

    function _expectStakeWithdrawn(address validator, address recipient, uint256 amount) internal {
        vm.expectEmit(true, true, false, false);
        emit StakeWithdrawn(validator, recipient, amount);
    }

    function _expectDelegationAdded(address validator, address delegator, uint256 amount) internal {
        vm.expectEmit(true, true, false, false);
        emit DelegationAdded(validator, delegator, amount);
    }

    function _expectDelegationRemoved(address validator, address delegator, uint256 amount) internal {
        vm.expectEmit(true, true, false, false);
        emit DelegationRemoved(validator, delegator, amount);
    }

    function _expectDelegationWithdrawn(address validator, address recipient, uint256 amount) internal {
        vm.expectEmit(true, true, false, false);
        emit DelegationWithdrawn(validator, recipient, amount);
    }

    function _expectValidatorStakeSlashed(address validator, uint256 amount) internal {
        vm.expectEmit(true, false, false, false);
        emit ValidatorStakeSlashed(validator, amount);
    }

    // for CustomChildChainManager
    function _expectValidatorRegistered(address validator, address owner, bytes memory pubKey, bytes memory blsKey)
        internal
    {
        vm.expectEmit(true, false, false, false);
        emit ValidatorRegistered(validator, owner, pubKey, blsKey);
    }

    function _expectValidatorDeactivated(address validator) internal {
        vm.expectEmit(true, false, false, false);
        emit ValidatorDeactivated(validator);
    }

    function _expectGenesisFinalized(uint256 amountValidators) internal {
        vm.expectEmit(false, false, false, false);
        emit GenesisFinalized(amountValidators);
    }

    function _expectStakingEnabled() internal {
        vm.expectEmit(false, false, false, false);
        emit StakingEnabled();
    }

    // for DepositManager
    function _expectTokenDeposit(address token, address recipient, address depositor, uint256 amount) internal {
        vm.expectEmit(true, true, false, false);
        emit TokenDeposit(token, recipient, depositor, amount);
    }

    function _expectTokenWithdraw(address token, address recipient, address withdrawer, uint256 amount) internal {
        vm.expectEmit(true, true, false, false);
        emit TokenWithdraw(token, recipient, withdrawer, amount);
    }

    // for WithdrawHandler
    function _expectMintableTokenDeposit(address token, address recipient, address depositor, uint256 amount)
        internal
    {
        vm.expectEmit(true, true, false, false);
        emit MintableTokenDeposit(token, recipient, depositor, amount);
    }

    function _expectMintableTokenWithdraw(address token, address recipient, address withdrawer, uint256 amount)
        internal
    {
        vm.expectEmit(true, true, false, false);
        emit MintableTokenWithdraw(token, recipient, withdrawer, amount);
    }

    // for CheckpointManager
    function _expectCheckpointSubmitted(uint64 epoch, uint64 blockNumber, bytes32 eventRoot) internal {
        vm.expectEmit(true, true, false, false);
        emit CheckpointSubmitted(epoch, blockNumber, eventRoot);
    }

    // for ExitHelper
    function _expectExitProcessed(uint256 id, bool success, bytes memory returnData) internal {
        vm.expectEmit(true, true, false, false);
        emit ExitProcessed(id, success, returnData);
    }

    // for StateSender
    function _expectStateSynced(uint256 id, address sender, address receiver, bytes memory data) internal {
        vm.expectEmit(true, true, true, false);
        emit StateSynced(id, sender, receiver, data);
    }

    // for RegistryFactory
    function _expectChildChainCreated(
        uint256 chainId,
        address stateSender,
        address checkpointManager,
        address exitHelper,
        address childChainManager,
        address stakeManager,
        address depositManager,
        address withdrawHandler
    ) internal {
        vm.expectEmit(true, false, false, false);
        emit ChildChainCreated(
            chainId,
            stateSender,
            checkpointManager,
            exitHelper,
            childChainManager,
            stakeManager,
            depositManager,
            withdrawHandler
        );
    }

    // for RegistryManager
    function _expectRegistryFactorySet(address _factory) internal {
        vm.expectEmit(false, false, false, false);
        emit RegistryFactorySet(_factory);
    }

    // for RegistryManagerChildData
    function _expectContractAdded(bytes32 key, uint256 id, address _contract) internal {
        vm.expectEmit(true, false, false, false);
        emit ContractAdded(key, id, _contract);
    }
}
