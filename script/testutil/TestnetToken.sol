pragma solidity ^0.8.20;

import "@openzeppelin/contracts/utils/math/SafeMath.sol";

contract TestnetToken {
    using SafeMath for uint256;

    string public name;
    string public symbol;
    uint256 public decimals;
    uint256 internal _totalSupply;
    mapping(address => uint256) private _balances;
    mapping(address => mapping(address => uint256)) private _allowed;

    constructor(string memory _name, string memory _symbol) public {
        name = _name;
        symbol = _symbol;
        decimals = 6;
    }

    //ERC20
    function totalSupply() external view returns (uint256) {
        return _totalSupply;
    }

    function balanceOf(address account) external view returns (uint256) {
        return _balances[account];
    }

    function _transfer(address from, address to, uint256 value) internal {
        require(from != address(0), "transfer from the zero address");
        require(to != address(0), "transfer to the zero address");
        require(value <= _balances[from], "transfer amount exceeds balance");
        _balances[from] = _balances[from].sub(value);
        _balances[to] = _balances[to].add(value);
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        _transfer(msg.sender, to, amount);
        return true;
    }

    function allowance(address owner, address spender) external view returns (uint256) {
        return _allowed[owner][spender];
    }

    function _approve(address owner, address spender, uint256 value) internal {
        require(owner != address(0), "approve from the zero address");
        require(spender != address(0), "approve to the zero address");
        _allowed[owner][spender] = value;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        _approve(msg.sender, spender, amount);
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        require(amount <= _allowed[from][msg.sender], "transfer amount exceeds allowance");

        _transfer(from, to, amount);
        _allowed[from][msg.sender] = _allowed[from][msg.sender].sub(amount);
        return true;
    }

    // IERC20Mintable
    function mint(address to, uint256 amount) external returns (bool) {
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
    function burn(uint256 amount) external returns (bool) {
        _burn(msg.sender, amount);
        return true;
    }

    function burnFrom(address account, uint256 amount) external returns (bool) {
        _burn(account, amount);
        _allowed[account][msg.sender] = _allowed[account][msg.sender].sub(amount);
        return true;
    }
}
