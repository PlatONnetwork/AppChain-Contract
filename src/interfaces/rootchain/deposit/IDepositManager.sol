pragma solidity ^0.8.20;

interface IDepositManager {
    event TokenDeposit(address indexed token, address indexed recipient, address depositor, uint256 amount);
    event TokenWithdraw(address indexed token, address indexed recipient, address withdrawer, uint256 amount);

    function onL2StateReceive(uint256, /*id*/ address sender, bytes calldata data) external;

    function deposit(address recipient, uint256 amount) external;
}
