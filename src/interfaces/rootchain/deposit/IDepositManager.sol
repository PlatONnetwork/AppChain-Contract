pragma solidity ^0.8.20;

import "../IL2StateReceiver.sol";

interface IDepositManager is IL2StateReceiver {
    event TokenDeposit(address indexed token, address indexed recipient, address depositor, uint256 amount);
    event TokenWithdraw(address indexed token, address indexed recipient, address withdrawer, uint256 amount);

    function deposit(address recipient, uint256 amount) external;
}
