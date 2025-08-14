// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

// This interface defines the external functions of the Uniswap V2 Router contract.
// It's basically a "menu" of what functions exist so other contracts can call them
// without re-implementing the logic (the actual router logic lives in Uniswap’s deployed contract).
interface IUniswapV2Router02 {

    // Returns the address of the Uniswap V2 Factory contract, which manages pairs and liquidity pools.
    function factory() external pure returns (address);

    // Returns the address of WETH (Wrapped ETH) used in the router for ETH swaps.
    function WETH() external pure returns (address);

    // Lets you add liquidity to a token–token pair pool.
    // You supply your desired amounts of both tokens, plus min amounts to protect against slippage.
    // Returns the final amounts actually deposited and the LP tokens (liquidity) minted.
    function addLiquidity(
        address tokenA,
        address tokenB,
        uint amountADesired,
        uint amountBDesired,
        uint amountAMin,
        uint amountBMin,
        address to,
        uint deadline
    ) external returns (uint amountA, uint amountB, uint liquidity);

    // Same as above but for ETH-token pairs, where ETH is wrapped into WETH internally.
    // This function is payable because it needs to receive ETH directly.
    function addLiquidityETH(
        address token,
        uint amountTokenDesired,
        uint amountTokenMin,
        uint amountETHMin,
        address to,
        uint deadline
    ) external payable returns (uint amountToken, uint amountETH, uint liquidity);

    // Removes liquidity from a token–token pair pool.
    // You burn LP tokens and get back the underlying tokens.
    // The min amounts protect against price changes during the transaction.
    function removeLiquidity(
        address tokenA,
        address tokenB,
        uint liquidity,
        uint amountAMin,
        uint amountBMin,
        address to,
        uint deadline
    ) external returns (uint amountA, uint amountB);

    // Removes liquidity from an ETH–token pair pool.
    // WETH is unwrapped back into ETH before sending to `to`.
    function removeLiquidityETH(
        address token,
        uint liquidity,
        uint amountTokenMin,
        uint amountETHMin,
        address to,
        uint deadline
    ) external returns (uint amountToken, uint amountETH);

    // Swaps an exact amount of input tokens for as many output tokens as possible.
    // `amountOutMin` prevents the swap if too few tokens would be received (slippage protection).
    function swapExactTokensForTokens(
        uint amountIn,
        uint amountOutMin,
        address[] calldata path,  // The route of the swap (tokenA -> tokenB -> tokenC)
        address to,
        uint deadline
    ) external returns (uint[] memory amounts);

    // Swaps enough input tokens to receive an exact output amount.
    // `amountInMax` caps how many tokens you are willing to spend.
    function swapTokensForExactTokens(
        uint amountOut,
        uint amountInMax,
        address[] calldata path,
        address to,
        uint deadline
    ) external returns (uint[] memory amounts);

    // Same as `swapExactTokensForTokens` but starts with ETH instead of a token.
    // ETH is wrapped into WETH before swapping.
    function swapExactETHForTokens(
        uint amountOutMin,
        address[] calldata path,
        address to,
        uint deadline
    ) external payable returns (uint[] memory amounts);

    // Same as `swapTokensForExactTokens` but ends with ETH instead of a token.
    // WETH is unwrapped before sending to `to`.
    function swapTokensForExactETH(
        uint amountOut,
        uint amountInMax,
        address[] calldata path,
        address to,
        uint deadline
    ) external returns (uint[] memory amounts);

    // Swaps an exact number of tokens for at least `amountOutMin` worth of ETH.
    function swapExactTokensForETH(
        uint amountIn,
        uint amountOutMin,
        address[] calldata path,
        address to,
        uint deadline
    ) external returns (uint[] memory amounts);

    // Swaps enough ETH to get an exact amount of tokens, refunding excess ETH sent.
    function swapETHForExactTokens(
        uint amountOut,
        address[] calldata path,
        address to,
        uint deadline
    ) external payable returns (uint[] memory amounts);

    // Utility function: given an amount of token A and a pair's reserves, 
    // returns the equivalent amount of token B (without executing a swap).
    function quote(uint amountA, uint reserveA, uint reserveB) external pure returns (uint amountB);

    // Utility function: given an input amount and pair reserves, 
    // returns the maximum output token amount possible.
    function getAmountOut(uint amountIn, uint reserveIn, uint reserveOut) external pure returns (uint amountOut);

    // Utility function: given a desired output amount and pair reserves, 
    // returns the minimum input token amount required.
    function getAmountIn(uint amountOut, uint reserveIn, uint reserveOut) external pure returns (uint amountIn);

    // Utility function: given an input amount and swap path, 
    // returns all intermediate and final output amounts along the path.
    function getAmountsOut(uint amountIn, address[] calldata path) external view returns (uint[] memory amounts);

    // Utility function: given an output amount and swap path, 
    // returns all intermediate and final input amounts required along the path.
    function getAmountsIn(uint amountOut, address[] calldata path) external view returns (uint[] memory amounts);
}
