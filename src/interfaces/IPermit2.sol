// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

// This is the interface for Uniswap's "Permit2" contract.
// Permit2 is an upgraded token approval system: 
// It lets you approve token spending via an *off-chain signature* instead of an on-chain approve().
// That way, the spender (like our swap contract) can execute the transfer in a single transaction 
// without the user sending a separate approve transaction first.
interface IPermit2 {

    // --- DATA STRUCTURES ---

    // TokenPermissions — describes *what* token and *how much* can be spent.
    struct TokenPermissions {
        address token;   // ERC-20 token address
        uint256 amount;  // Max amount allowed to be spent
    }

    // PermitTransferFrom — a single-token permit for transferFrom().
    struct PermitTransferFrom {
        TokenPermissions permitted; // The token + amount details
        uint256 nonce;               // Prevents replay attacks — must be unique per permit
        uint256 deadline;            // Last valid time for the permit (unix timestamp)
    }

    // SignatureTransferDetails — the *actual transfer* parameters.
    struct SignatureTransferDetails {
        address to;              // Who gets the tokens
        uint256 requestedAmount; // How many tokens to actually send this time
    }

    // PermitBatchTransferFrom — same as PermitTransferFrom but for multiple tokens at once.
    struct PermitBatchTransferFrom {
        TokenPermissions[] permitted; // Array of tokens + amounts
        uint256 nonce;                 // Anti-replay
        uint256 deadline;              // Expiry
    }

    // --- MAIN FUNCTIONS ---

    // Single-token permit-based transfer
    // `permit` — describes the allowed token + max amount, expiry, and nonce
    // `transferDetails` — where to send the tokens & how much right now
    // `owner` — address that signed the permit
    // `signature` — EIP-712 signature proving the owner approved this
    function permitTransferFrom(
        PermitTransferFrom calldata permit,
        SignatureTransferDetails calldata transferDetails,
        address owner,
        bytes calldata signature
    ) external;

    // Multi-token permit-based transfer
    // Same idea, but for multiple tokens in one transaction
    function permitTransferFrom(
        PermitBatchTransferFrom calldata permit,
        SignatureTransferDetails[] calldata transferDetails,
        address owner,
        bytes calldata signature
    ) external;

    // EIP-712 domain separator — used when creating & verifying the signature
    // This ensures the signature is valid for this specific Permit2 contract on this chain.
    function DOMAIN_SEPARATOR() external view returns (bytes32);
}
