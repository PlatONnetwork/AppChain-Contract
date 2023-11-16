pragma solidity ^0.8.20;

import {LogicProxy} from "../../common/LogicProxy.sol";

contract WithdrawHandlerProxy is LogicProxy {
    constructor(address implementationContract) LogicProxy(implementationContract) {}
}
