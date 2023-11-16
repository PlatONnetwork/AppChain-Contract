pragma solidity ^0.8.20;

import {LogicProxy} from "../../common/LogicProxy.sol";

contract DepositManagerProxy is LogicProxy {
    constructor(address implementationContract) LogicProxy(implementationContract) {}
}
