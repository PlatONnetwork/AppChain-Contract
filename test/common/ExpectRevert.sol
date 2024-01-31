pragma solidity ^0.8.20;

import "forge-std/Test.sol";

contract ExpectRevert is Test {
    // for Initializable
    function _revertAlreadyInitialized() internal {
        vm.expectRevert(abi.encodePacked("Initializable: contract is already initialized"));
    }

    function _revertIsNotInitializing() internal {
        vm.expectRevert(abi.encodePacked("Initializable: contract is not initializing"));
    }

    function _revertIsInitializing() internal {
        vm.expectRevert(abi.encodePacked("Initializable: contract is initializing"));
    }

    // for OwnableUpgradeable
    function _revertIsNotOwner() internal {
        vm.expectRevert(abi.encodePacked("Ownable: caller is not the owner"));
    }

    function _revertZeroAddressOwner() internal {
        vm.expectRevert(abi.encodePacked("Ownable: new owner is the zero address"));
    }

    // for StakeManager
    function _revertChildChainManagerOnly() internal {
        vm.expectRevert(abi.encodePacked("StakeManager: ONLY_CHILD_CHAIN_MANAGER"));
    }

    function _revertInvalidStakeAmount() internal {
        vm.expectRevert(abi.encodePacked("StakeManager: INVALID_STAKE_AMOUNT"));
    }

    function _revertInvalidCommissionRate() internal {
        vm.expectRevert(abi.encodePacked("StakeManager: INVALID_COMMISSION_RATE"));
    }

    function _revertInvalidECDSAPubkey() internal {
        vm.expectRevert(abi.encodePacked("StakeManager: INVALIDA_ECDSA_PUBKEY"));
    }

    function _revertInvalidBLSPubkey() internal {
        vm.expectRevert(abi.encodePacked("StakeManager: INVALIDA_BLS_PUBKEY"));
    }

    function _revertInvalidValidator() internal {
        vm.expectRevert(abi.encodePacked("StakeManager: INVALID_VALIDATOR"));
    }

    function _revertInvalidDelegateAmount() internal {
        vm.expectRevert(abi.encodePacked("StakeManager: INVALID_DELEGATE_AMOUNT"));
    }

    // for StakeManagerStakingData
    function _revertExceedsValidatorStakeAmountWhenRemoveStakeAmount() internal {
        vm.expectRevert(abi.encodePacked("remove stake amount exceeds validator stake amount"));
    }

    function _revertExceedsTotalStakeAmountWhenRemoveStakeAmount() internal {
        vm.expectRevert(abi.encodePacked("remove stake amount exceeds total stake amount"));
    }

    function _revertExceedsDeleagationOfValidatorAmountWhenRemoveDelegateAmount() internal {
        vm.expectRevert(abi.encodePacked("remove delegation amount exceeds validator delegation amount"));
    }

    function _revertExceedsDelegationAmountWhenRemoveDelegateAmount() internal {
        vm.expectRevert(abi.encodePacked("remove delegation amount of delegator exceeds delegator delegation amount"));
    }

    function _revertExceedsTotalDelegateAmountWhenRemoveDelegateAmount() internal {
        vm.expectRevert(abi.encodePacked("remove delegation amount exceeds total delegation amount"));
    }

    function _revertExceedsTotalWithdrawStakeAmountWhenRemoveWithdrawStakeAmount() internal {
        vm.expectRevert(abi.encodePacked("remove withdrawable stake amount exceeds total amount"));
    }

    function _revertExceedsTotalWithdrawDelegationOfValidatorAmountWhenRemoveWithdrawDelegateAmount() internal {
        vm.expectRevert(
            abi.encodePacked(
                "remove withdrawable delegation amount exceeds total amount of validator withdraw delegation"
            )
        );
    }

    function _revertExceedsWithdrawDelegateAmountWhenRemoveWithdrawDelegateAmount() internal {
        vm.expectRevert(
            abi.encodePacked(
                "remove withdrawable delegation amount exceeds total amount of delegator withdraw delegation"
            )
        );
    }

    // CustomChildChainManager
    function _revertDeactivateValidator() internal {
        // revert ErrrorXxx("msg")
        vm.expectRevert(abi.encodeWithSelector(bytes4(keccak256("Unauthorized(string)")), "DEACTIVATED VALIDATOR"));
    }

    function _revertInvalidIntializeInput() internal {
        vm.expectRevert(abi.encodePacked("CustomChildChainManager: INVALID_INITIALIZE_INPUT"));
    }

    function _revertInvalidExitHelperForCustomChildChainManager() internal {
        vm.expectRevert(abi.encodePacked("CustomChildChainManager: ONLY_EXIT_HELPER"));
    }

    function _revertInvalidChildStakeHandler() internal {
        vm.expectRevert(abi.encodePacked("CustomChildChainManager: ONLY_CHILD_STAKE_HANDLER"));
    }

    function _revertInvalidMethodSignatureForCustomChildChainManager() internal {
        vm.expectRevert(abi.encodePacked("CustomChildChainManager: INVALID_METHOD_SIGNATURE"));
    }

    function _revertWaitForGenesis() internal {
        // revert ErrrorXxx("msg")
        vm.expectRevert(abi.encodeWithSelector(bytes4(keccak256("Unauthorized(string)")), "Wait for genesis"));
    }

    function _revertAlreadyActivateValidator() internal {
        // revert ErrrorXxx("msg")
        vm.expectRevert(
            abi.encodeWithSelector(bytes4(keccak256("Unauthorized(string)")), "VALIDATOR ALREADY ACTIVATED")
        );
    }

    // for ChildChainManager
    function _revertStakeManagerOnly() internal {
        vm.expectRevert(abi.encodePacked("ChildChainManager: ONLY_STAKE_MANAGER"));
    }

    // for DepositManager
    function _revertInvalidExitHelperForDepositManager() internal {
        vm.expectRevert(abi.encodePacked("DepositManager: ONLY_EXIT_HELPER"));
    }

    function _revertInvalidChildDepositHandler() internal {
        vm.expectRevert(abi.encodePacked("DepositManager: ONLY_CHILD_DEPOSIT_HANDLER"));
    }

    function _revertInvalidMethodSignatureForDepositManager() internal {
        vm.expectRevert(abi.encodePacked("DepositManager: INVALID_METHOD_SIGNATURE"));
    }

    // for WithdrawHandler
    function _revertInvalidExitHelperForWithdrawHandler() internal {
        vm.expectRevert(abi.encodePacked("WithdrawHandler: ONLY_EXIT_HELPER"));
    }

    function _revertInvalidChildWithdrawManager() internal {
        vm.expectRevert(abi.encodePacked("WithdrawHandler: ONLY_CHILD_WITHDRAW_MANAGER"));
    }

    function _revertInvalidMethodSignatureForWithdrawHandler() internal {
        vm.expectRevert(abi.encodePacked("WithdrawHandler: INVALID_METHOD_SIGNATURE"));
    }

    function _revertInvalidMintForWithdrawManager() internal {
        vm.expectRevert(abi.encodePacked("WithdrawHandler: MINT_FAILED"));
    }

    function _revertInvalidBurnForWithdrawManager() internal {
        vm.expectRevert(abi.encodePacked("WithdrawHandler: BURN_FAILED"));
    }

    // for CheckpointManager
    function _revertInvalidInitializerForCheckpointManager() internal {
        vm.expectRevert(abi.encodePacked("CheckpointManager: INVALID INITIALIZER"));
    }

    function _revertInvalidValidatorSetHashForCheckpointManager() internal {
        vm.expectRevert(abi.encodePacked("INVALID_VALIDATOR_SET_HASH"));
    }

    function _revertInvalidExtendRootForCheckpointManager() internal {
        vm.expectRevert(abi.encodePacked("INVALID_EXTEND_ROOT"));
    }

    function _revertNoEventRootForBlockNumber() internal {
        vm.expectRevert(abi.encodePacked("NO_EVENT_ROOT_FOR_BLOCK_NUMBER"));
    }

    function _revertNotEventRootForEpoch() internal {
        vm.expectRevert(abi.encodePacked("NO_EVENT_ROOT_FOR_EPOCH"));
    }

    function _revertSignatureVerifyFailedForCheckpointManager() internal {
        vm.expectRevert(abi.encodePacked("SIGNATURE_VERIFICATION_FAILED"));
    }

    function _revertIncorrectlySizedBLSPublicKey() internal {
        vm.expectRevert(abi.encodePacked("incorrectly sized public key"));
    }

    function _revertInvalidEpochForCheckpointManager() internal {
        vm.expectRevert(abi.encodePacked("INVALID_EPOCH"));
    }

    function _revertEmptyCheckpointForCheckpointManager() internal {
        vm.expectRevert(abi.encodePacked("EMPTY_CHECKPOINT"));
    }

    // for ExitHelper
    function _revertNotInitializerForExitHelper() internal {
        vm.expectRevert(abi.encodePacked("ExitHelper: NOT_INITIALIZED"));
    }

    function _revertInvalidCheckpointManagerForExitHelper() internal {
        vm.expectRevert(abi.encodePacked("ExitHelper: INVALID_CHECKPOINT_MANAGER"));
    }

    function _revertAlreadyProcessedExit() internal {
        vm.expectRevert(abi.encodePacked("ExitHelper: EXIT_ALREADY_PROCESSED"));
    }

    function _revertInvalidProofForExitHelper() internal {
        vm.expectRevert(abi.encodePacked("ExitHelper: INVALID_PROOF"));
    }

    // for StateSender
    function _revertInvalidReceiverForStateSender() internal {
        vm.expectRevert(abi.encodePacked("INVALID_RECEIVER"));
    }

    function _revertExceedsMaxLengthForStateSender() internal {
        vm.expectRevert(abi.encodePacked("EXCEEDS_MAX_LENGTH"));
    }

    // for RegistryFactory
    function _revertChainIdAlreadySetForRegistryFactory() internal {
        vm.expectRevert(abi.encodePacked("chainId already set"));
    }

    function _revertTokenAlreadySetForRegistryFactory() internal {
        vm.expectRevert(abi.encodePacked("token already set"));
    }

    function _revertRegistryChildchainFailedForRegistryFactory() internal {
        vm.expectRevert(abi.encodePacked("register childchain failed"));
    }

    // for RegistryManager
    function _revertInvalidOperatorForRegistryManager() internal {
        vm.expectRevert(abi.encodePacked("RegistryManager: INVALID_OPERATOR"));
    }

    function _revertInvalidOwnerForRegistryManager() internal {
        vm.expectRevert(abi.encodePacked("RegistryManager: INVALID_OWNER"));
    }

    function _revertInvalidRegistryFactoryForRegistryManager() internal {
        vm.expectRevert(abi.encodePacked("RegistryManager: INVALID_REGISTRY_FACTORY"));
    }

    // for RegistryManagerChildData
    function _revertInvalidChildchainIdForRegistryManagerChildData() internal {
        vm.expectRevert(abi.encodePacked("RegistryManagerChildData: INVALID_CHILD_CHAIN_ID"));
    }

    function _revertInvalidTokenAddressForRegistryManagerChildData() internal {
        vm.expectRevert(abi.encodePacked("RegistryManagerChildData: INVALID_TOKEN_ADDRESS"));
    }

    function _revertInvalidContractForRegistryManagerChildData() internal {
        vm.expectRevert(abi.encodePacked("RegistryManagerChildData: INVALID_CONTRACT"));
    }
}
