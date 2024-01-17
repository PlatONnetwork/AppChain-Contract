pragma solidity ^0.8.20;

import "../IL2StateReceiver.sol";

interface IWithdrawHandler is IL2StateReceiver {
    event MintableTokenDeposit(address indexed token, address indexed recipient, address depositor, uint256 amount);
    event MintableTokenWithdraw(address indexed token, address indexed recipient, address withdrawer, uint256 amount);

    function withdraw(address recipient, uint256 amount) external;
}
