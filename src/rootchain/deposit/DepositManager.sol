pragma solidity ^0.8.20;

import "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts/utils/Context.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "../../interfaces/rootchain/deposit/IDepositManager.sol";
import "../../interfaces/rootchain/registry/IRegistryManager.sol";
import "../../interfaces/common/IStateSender.sol";

contract DepositManager is Context, IDepositManager, Initializable {
    using SafeERC20 for IERC20;

    bytes32 public constant DEPOSIT_SIG = keccak256("DEPOSIT");
    bytes32 public constant WITHDRAW_SIG = keccak256("WITHDRAW");

    IRegistryManager public registryManager;
    IStateSender private _stateSender;
    address private _childDepositHandler; // DepositHandler address on ChildChain
    address private _exitHelper;

    constructor() {
        _disableInitializers(); // To prevent the implementation contract from being used.
    }

    function initialize(
        address newRegistryManager,
        address newStateSender,
        address newChildDepositHandler,
        address newExitHelper
    ) public initializer {
        registryManager = IRegistryManager(newRegistryManager);
        _stateSender = IStateSender(newStateSender);
        _childDepositHandler = newChildDepositHandler;
        _exitHelper = newExitHelper;
    }

    function onL2StateReceive(uint256, /*id*/ address sender, bytes calldata data) external {
        require(msg.sender == _exitHelper, "DepositManager: ONLY_EXIT_HELPER");
        require(sender == _childDepositHandler, "DepositManager: ONLY_CHILD_DEPOSIT_HANDLER");

        if (bytes32(data[:32]) == WITHDRAW_SIG) {
            (, address withdrawer, address recipient, uint256 amount) =
                abi.decode(data, (bytes32, address, address, uint256));
            _withdraw(withdrawer, recipient, amount);
        } else {
            revert("DepositManager: INVALID_METHOD_SIGNATURE");
        }
    }

    /**
     * @inheritdoc IDepositManager
     */
    function deposit(address recipient, uint256 amount) external {
        _deposit(recipient, amount);
    }

    function _deposit(address recipient, uint256 amount) private {
        uint256 id = registryManager.idFor(address(this));
        address token = registryManager.tokenOf(id);
        IERC20(token).safeTransferFrom(_msgSender(), address(this), amount);
        _stateSender.syncState(_childDepositHandler, abi.encode(DEPOSIT_SIG, _msgSender(), recipient, amount));
        // slither-disable-next-line reentrancy-events
        emit TokenDeposit(token, recipient, _msgSender(), amount);
    }

    function _withdraw(address withdrawer, address recipient, uint256 amount) private {
        uint256 id = registryManager.idFor(address(this));
        address token = registryManager.tokenOf(id);
        IERC20(token).safeTransfer(recipient, amount);
        // slither-disable-next-line reentrancy-events
        emit TokenWithdraw(token, recipient, withdrawer, amount);
    }

    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
