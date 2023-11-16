pragma solidity ^0.8.20;

interface IWithdrawHandler {
    event MintableTokenDeposit(address indexed token, address indexed recipient, address depositor, uint256 amount);
    event MintableTokenWithdraw(address indexed token, address indexed recipient, address withdrawer, uint256 amount);

    function onL2StateReceive(uint256, /*id*/ address sender, bytes calldata data) external;

    function withdraw(address recipient, uint256 amount) external;
}
