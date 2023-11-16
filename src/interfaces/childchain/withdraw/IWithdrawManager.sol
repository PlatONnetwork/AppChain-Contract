pragma solidity ^0.8.20;

interface IWithdrawManager {
    function onStateReceive(uint256, /* id */ address sender, bytes calldata data) external;

    function deposit(address recipient, uint256 amount) external;
}
