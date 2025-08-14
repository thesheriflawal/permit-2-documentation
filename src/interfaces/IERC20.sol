// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

// This is the standard ERC-20 token interface.  
// It doesn’t contain any logic — it just declares the *functions* and *events* 
// that any ERC-20 compliant token must have.  
// Other contracts (like our PermitSwapEIP712) can call these functions without knowing how the token is implemented internally.
interface IERC20 {

    // Returns the total amount of tokens that exist (minted - burned).
    function totalSupply() external view returns (uint256);

    // Returns how many tokens an account currently owns.
    function balanceOf(address account) external view returns (uint256);

    // Moves `amount` tokens from msg.sender to `to`.
    // Returns true if successful.
    function transfer(address to, uint256 amount) external returns (bool);

    // Returns how many tokens `spender` is currently allowed to spend 
    // on behalf of `owner` (set by approve()).
    function allowance(address owner, address spender) external view returns (uint256);

    // Sets `spender`'s allowance to `amount` for msg.sender's tokens.
    // Returns true if successful.
    function approve(address spender, uint256 amount) external returns (bool);

    // Moves `amount` tokens from `from` to `to`, if msg.sender has enough allowance from `from`.
    // Returns true if successful.
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    
    // This event is fired whenever tokens are moved from one account to another.
    // (Even when they are minted (from address 0) or burned (to address 0).)
    event Transfer(address indexed from, address indexed to, uint256 value);

    // This event is fired whenever an allowance is set via approve().
    event Approval(address indexed owner, address indexed spender, uint256 value);
}
