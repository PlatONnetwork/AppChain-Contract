pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "../../src/interfaces/token/IChildToken.sol";

contract TestnetToken is IChildToken {
    using SafeMath for uint256;

    string private _name;
    string private _symbol;
    uint256 internal _totalSupply;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowed;

    constructor(string memory name, string memory symbol) public {
        _name = name;
        _symbol = symbol;
    }

    //ERC20
    function totalSupply() external view override returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) external view override returns (uint256) {
        return _balances[account];
    }

    function _transfer(address from, address to, uint256 value) internal {
        require(from != address(0), "transfer from the zero address");
        require(to != address(0), "transfer to the zero address");
        require(value <= _balances[from], "transfer amount exceeds balance");
        _balances[from] = _balances[from].sub(value);
        _balances[to] = _balances[to].add(value);
    }

    function transfer(address to, uint256 value) external override returns (bool) {
        _transfer(msg.sender, to, value);
        return true;
    }

    function allowance(address owner, address spender) external view override returns (uint256) {
        return _allowed[owner][spender];
    }

    function _approve(address owner, address spender, uint256 value) internal {
        require(owner != address(0), "approve from the zero address");
        require(spender != address(0), "approve to the zero address");
        _allowed[owner][spender] = value;
    }

    function approve(address spender, uint256 value) external override returns (bool) {
        _approve(msg.sender, spender, value);
        return true;
    }

    function transferFrom(address from, address to, uint256 value) external override returns (bool) {
        require(value <= _allowed[from][msg.sender], "transfer amount exceeds allowance");

        _transfer(from, to, value);
        _allowed[from][msg.sender] = _allowed[from][msg.sender].sub(value);
        return true;
    }

    // IERC20Mintable
    function mint(address to, uint256 amount) external override returns (bool) {
        require(amount > 0, "mint amount not greater than 0");
        _totalSupply = _totalSupply.add(amount);
        _balances[to] = _balances[to].add(amount);
        return true;
    }

    function _burn(address account, uint256 amount) internal {
        uint256 balance = _balances[account];
        require(amount > 0, "burn amount not greater than 0");
        require(amount <= balance, "burn amount exceeds balance");

        _totalSupply = _totalSupply.sub(amount);
        _balances[account] = balance.sub(amount);
    }

    // ERC20Burnable
    function burn(uint256 amount) external override returns (bool) {
        _burn(msg.sender, amount);
        return true;
    }

    function burnFrom(address account, uint256 amount) external override returns (bool) {
        _burn(account, amount);
        _allowed[account][msg.sender] = _allowed[account][msg.sender].sub(amount);
        return true;
    }
}
