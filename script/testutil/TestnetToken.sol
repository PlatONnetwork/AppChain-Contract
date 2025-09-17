pragma solidity ^0.8.20;

import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";

contract TestnetToken is ERC20 {
    constructor(string memory name_, string memory symbol_) ERC20(name_, symbol_) {}

    // IERC20Mintable
    function mint(address to, uint256 amount) external returns (bool) {
        require(amount > 0, "mint amount not greater than 0");
        _mint(to, amount);
        return true;
    }

    // ERC20Burnable
    function burn(uint256 amount) external returns (bool) {
        _burn(msg.sender, amount);
        return true;
    }

    function burnFrom(address account, uint256 amount) external returns (bool) {
        address spender = _msgSender();
        _spendAllowance(account, spender, amount);
        _burn(account, amount);
        return true;
    }
}
