pragma solidity ^0.8.20;

import {AdminUpgradeabilityProxy} from "./upgradeability/AdminUpgradeabilityProxy.sol";

contract LogicProxy is AdminUpgradeabilityProxy {
    event Received(address indexed sender, uint256 value);

    constructor(address implementationContract) AdminUpgradeabilityProxy(implementationContract) {}

    receive() external payable virtual {
        if (msg.value > 0) emit Received(msg.sender, msg.value);
    }
}
