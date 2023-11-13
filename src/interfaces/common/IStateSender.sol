pragma solidity ^0.8.20;

interface IStateSender {
    function syncState(address receiver, bytes calldata data) external;
}
