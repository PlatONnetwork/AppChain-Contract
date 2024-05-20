pragma solidity ^0.8.20;

import "@openzeppelin-upgradeable/contracts/proxy/utils/Initializable.sol";
import "@openzeppelin/contracts/utils/Context.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "../../interfaces/rootchain/withdraw/IWithdrawHandler.sol";
import "../../interfaces/rootchain/registry/IRegistryManager.sol";
import "../../interfaces/common/IStateSender.sol";
import "../../interfaces/token/IChildToken.sol";

contract WithdrawHandler is Context, IWithdrawHandler, Initializable {
    using SafeERC20 for IERC20;

    bytes32 public constant DEPOSIT_SIG = keccak256("DEPOSIT");
    bytes32 public constant WITHDRAW_SIG = keccak256("WITHDRAW");

    IRegistryManager public registryManager;
    IStateSender private _stateSender;
    address private _childWithdrawManager; // WithdrawManager address on ChildChain
    address private _exitHelper;

    constructor() {
        _disableInitializers(); // To prevent the implementation contract from being used.
    }

    function initialize(
        address newRegistryManager,
        address newStateSender,
        address newChildWithdrawManager,
        address newExitHelper
    ) public initializer {
        registryManager = IRegistryManager(newRegistryManager);
        _stateSender = IStateSender(newStateSender);
        _childWithdrawManager = newChildWithdrawManager;
        _exitHelper = newExitHelper;
    }

    function onL2StateReceive(uint256, /*id*/ address sender, bytes calldata data) external {
        require(_msgSender() == _exitHelper, "WithdrawHandler: ONLY_EXIT_HELPER");
        require(sender == _childWithdrawManager, "WithdrawHandler: ONLY_CHILD_WITHDRAW_MANAGER");

        if (bytes32(data[:32]) == DEPOSIT_SIG) {
            (, address depositor, address recipient, uint256 amount) =
                abi.decode(data, (bytes32, address, address, uint256));
            _deposit(depositor, recipient, amount);
        } else {
            revert("WithdrawHandler: INVALID_METHOD_SIGNATURE");
        }
    }

    function _deposit(address depositor, address recipient, uint256 amount) private {
        uint256 id = registryManager.idFor(address(this));
        address token = registryManager.tokenOf(id);

        require(IChildToken(token).mint(recipient, amount), "WithdrawHandler: MINT_FAILED");

        // slither-disable-next-line reentrancy-events
        emit MintableTokenDeposit(token, recipient, depositor, amount);
    }

    function _withdraw(address recipient, uint256 amount) private {
        uint256 id = registryManager.idFor(address(this));
        address token = registryManager.tokenOf(id);

        require(IChildToken(token).burnFrom(_msgSender(), amount), "WithdrawHandler: BURN_FAILED");
        _stateSender.syncState(_childWithdrawManager, abi.encode(WITHDRAW_SIG, _msgSender(), recipient, amount));

        // slither-disable-next-line reentrancy-events
        emit MintableTokenWithdraw(token, recipient, _msgSender(), amount);
    }

    /**
     * @inheritdoc IWithdrawHandler
     */
    function withdraw(address recipient, uint256 amount) external {
        _withdraw(recipient, amount);
    }

    // slither-disable-next-line unused-state,naming-convention
    uint256[50] private __gap;
}
