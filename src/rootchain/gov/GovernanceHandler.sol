pragma solidity ^0.8.20;

import "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts/utils/Context.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/Address.sol";
import "../../interfaces/rootchain/deposit/IDepositManager.sol";
import "../../interfaces/rootchain/registry/IRegistryManager.sol";
import "../../interfaces/common/IStateSender.sol";

contract GovernanceHandler is Context, Initializable {

    address private _childGovernanceManager; // DepositHandler address on ChildChain
    address private _exitHelper;

    event ProposalExecuted(
        uint256 proposalId,
        address[] targets,
        uint256[] values,
        bytes[] calldatas,
        bytes32 description
    );

    constructor() {
        _disableInitializers(); // To prevent the implementation contract from being used.
    }

    function initialize(
        address newChildGovernanceManager,
        address newExitHelper
    ) public initializer {
        _childGovernanceManager = newChildGovernanceManager;
        _exitHelper = newExitHelper;
    }

    function onL2StateReceive(uint256, /*id*/ address sender, bytes calldata data) external {
        require(msg.sender == _exitHelper, "DepositManager: ONLY_EXIT_HELPER");
        require(sender == _childGovernanceManager, "DepositManager: ONLY_CHILD_GOVERNANCE_HANDLER");

        (uint256 proposalId, address[] memory targets, uint256[] memory values, bytes[] memory calldatas, bytes32 description) =
            abi.decode(data, (uint256, address[], uint256[], bytes[], bytes32));
        emit ProposalExecuted(proposalId, targets, values, calldatas, description);
        _execute(proposalId, targets, values, calldatas, description);

    }
    
    function _execute(
        uint256, /* proposalId */
        address[] memory targets,
        uint256[] memory values,
        bytes[] memory calldatas,
        bytes32 /*descriptionHash*/
    ) internal virtual {
        string memory errorMessage = "GovernanceManager: call reverted without message";
        for (uint256 i = 0; i < targets.length; ++i) {
        (bool success, bytes memory returndata) = targets[i].call{value: values[i]}(calldatas[i]);
            Address.verifyCallResult(success, returndata, errorMessage);
        }
    }
    
    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
