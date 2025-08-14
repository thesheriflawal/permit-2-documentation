// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

// Bringing in the IERC20 interface so we can declare this contract follows ERC20 rules
import "../interfaces/IERC20.sol";

// A simple ERC20 token mock implementation.
// This is useful for testing — you can mint, burn, and set allowances without needing real tokens.
contract ERC20Mock is IERC20 {
    // Tracks how many tokens each address owns
    mapping(address => uint256) private _balances;
    // Tracks how many tokens an owner allows another address (spender) to use
    mapping(address => mapping(address => uint256)) private _allowances;

    // The total number of tokens in existence
    uint256 private _totalSupply;
    // Token name, symbol, and decimal count (metadata for humans & UI)
    string public name;
    string public symbol;
    uint8 public decimals;

    // Creates the token with metadata and optionally mints an initial supply
    constructor(
        string memory _name,
        string memory _symbol,
        uint8 _decimals,
        uint256 _initialSupply
    ) {
        name = _name;
        symbol = _symbol;
        decimals = _decimals;
        
        // If initial supply is > 0, mint those tokens to the deployer
        if (_initialSupply > 0) {
            _mint(msg.sender, _initialSupply);
        }
    }

    // Returns how many tokens exist in total
    function totalSupply() public view override returns (uint256) {
        return _totalSupply;
    }

    // Returns how many tokens a specific address owns
    function balanceOf(address account) public view override returns (uint256) {
        return _balances[account];
    }

    // Transfers tokens from the sender to another address
    function transfer(address to, uint256 amount) public override returns (bool) {
        address owner = msg.sender;
        _transfer(owner, to, amount);
        return true;
    }

    // Returns how many tokens an owner has approved a spender to use
    function allowance(address owner, address spender) public view override returns (uint256) {
        return _allowances[owner][spender];
    }

    // Allows another address to spend the sender's tokens
    function approve(address spender, uint256 amount) public override returns (bool) {
        address owner = msg.sender;
        _approve(owner, spender, amount);
        return true;
    }

    // Moves tokens from one address to another using an allowance
    function transferFrom(address from, address to, uint256 amount) public override returns (bool) {
        address spender = msg.sender;
        _spendAllowance(from, spender, amount); // reduces allowance
        _transfer(from, to, amount); // actually moves tokens
        return true;
    }

    // Public mint function for tests (normally onlyOwner in real tokens)
    function mint(address to, uint256 amount) public {
        _mint(to, amount);
    }
    
    // Public burn function for tests (destroys tokens from a given address)
    function burn(address from, uint256 amount) public {
        _burn(from, amount);
    }

    // Directly sets the allowance (bypasses approve flow — for testing)
    function setAllowance(address owner, address spender, uint256 amount) public {
        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    // Internal mint logic — creates tokens and assigns to "to"
    function _mint(address to, uint256 amount) internal {
        require(to != address(0), "ERC20: mint to the zero address");

        _totalSupply += amount;
        unchecked {
            _balances[to] += amount;
        }
        emit Transfer(address(0), to, amount);
    }

    // Internal burn logic — destroys tokens from "from"
    function _burn(address from, uint256 amount) internal {
        require(from != address(0), "ERC20: burn from the zero address");

        uint256 accountBalance = _balances[from];
        require(accountBalance >= amount, "ERC20: burn amount exceeds balance");
        unchecked {
            _balances[from] = accountBalance - amount;
            _totalSupply -= amount;
        }

        emit Transfer(from, address(0), amount);
    }

    // Internal transfer logic — moves tokens between two addresses
    function _transfer(address from, address to, uint256 amount) internal {
        require(from != address(0), "ERC20: transfer from the zero address");
        require(to != address(0), "ERC20: transfer to the zero address");

        uint256 fromBalance = _balances[from];
        require(fromBalance >= amount, "ERC20: transfer amount exceeds balance");
        unchecked {
            _balances[from] = fromBalance - amount;
            _balances[to] += amount;
        }

        emit Transfer(from, to, amount);
    }

    // Internal approve logic — sets allowance for a spender
    function _approve(address owner, address spender, uint256 amount) internal {
        require(owner != address(0), "ERC20: approve from the zero address");
        require(spender != address(0), "ERC20: approve to the zero address");

        _allowances[owner][spender] = amount;
        emit Approval(owner, spender, amount);
    }

    // Internal logic for spending an allowance before transferFrom
    function _spendAllowance(address owner, address spender, uint256 amount) internal {
        uint256 currentAllowance = allowance(owner, spender);
        // Max uint256 means "infinite allowance" (no decrease)
        if (currentAllowance != type(uint256).max) {
            require(currentAllowance >= amount, "ERC20: insufficient allowance");
            unchecked {
                _approve(owner, spender, currentAllowance - amount);
            }
        }
    }

    // Initializes a standard token in one function call
    // Prevents re-initialization by checking if "name" is empty
    function initializeStandardToken(
        string memory _name,
        string memory _symbol,
        uint256 _initialSupply,
        address _recipient
    ) external {
        require(bytes(name).length == 0, "Already initialized");
        name = _name;
        symbol = _symbol;
        decimals = 18; // standard ERC20 decimal count
        if (_initialSupply > 0) {
            _mint(_recipient, _initialSupply * 10**18);
        }
    }
}
