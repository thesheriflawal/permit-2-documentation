// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

// Foundry's Script utility — allows writing deployment & automation scripts
import "forge-std/Script.sol";
// Foundry's console logging — for printing debug/deployment info
import "forge-std/console.sol";

// The contract we're deploying
import "../src/PermitSwapEIP712.sol";
// ERC20 mock contract for deploying test tokens
import "../src/mocks/ERC20Mock.sol";

/*  
    DeployBase — A base contract containing shared deployment logic for PermitSwapEIP712.
    Other scripts (local, testnet, mainnet) inherit from this to avoid repeating code.
*/
contract DeployBase is Script {
    // ====== Uniswap V2 Router addresses on different chains ======
    address constant UNISWAP_V2_ROUTER_MAINNET = 0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D;
    address constant UNISWAP_V2_ROUTER_SEPOLIA = 0xC532a74256D3Db42D0Bf7a0400fEFDbad7694008;
    address constant UNISWAP_V2_ROUTER_GOERLI = 0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D;
    
    // ====== Permit2 contract addresses (same on many chains) ======
    address constant PERMIT2_MAINNET = 0x000000000022D473030F116dDEE9F6B43aC78BA3;
    address constant PERMIT2_SEPOLIA = 0x000000000022D473030F116dDEE9F6B43aC78BA3;
    address constant PERMIT2_GOERLI = 0x000000000022D473030F116dDEE9F6B43aC78BA3;

    /*
        Returns the correct Uniswap router address for the given chain ID.
        This allows the script to automatically deploy to multiple networks without hardcoding each time.
    */
    function getRouterAddress(uint256 chainId) internal pure returns (address) {
        if (chainId == 1) { 
            return UNISWAP_V2_ROUTER_MAINNET; // Mainnet
        } else if (chainId == 5) { 
            return UNISWAP_V2_ROUTER_GOERLI; // Goerli
        } else if (chainId == 11155111) { 
            return UNISWAP_V2_ROUTER_SEPOLIA; // Sepolia
        } else if (chainId == 31337) { // Anvil local chain ID
            return address(0x1234567890123456789012345678901234567890); // Dummy local router
        } else {
            revert("Unsupported chain ID for router"); // Prevents accidental deployment to unknown chain
        }
    }
    
    /*
        Returns the correct Permit2 contract address for the given chain ID.
        Permit2 is a universal approval system by Uniswap.
    */
    function getPermit2Address(uint256 chainId) internal pure returns (address) {
        if (chainId == 1) {
            return PERMIT2_MAINNET;
        } else if (chainId == 5) { 
            return PERMIT2_GOERLI;
        } else if (chainId == 11155111) {
            return PERMIT2_SEPOLIA;
        } else if (chainId == 31337) {
            return address(0); // No Permit2 on local testing
        } else {
            return PERMIT2_MAINNET; // Default fallback
        }
    }

    /*
        Deploys mock ERC20 tokens for local/testnet environments so swaps can be tested without real tokens.
        Each token is minted with a large supply to the deployer.
    */
    function deployMockTokens() internal {
        console.log("\n=== Deploying Mock Tokens for Testing ===");

        ERC20Mock mockUSDC = new ERC20Mock("Mock USDC", "USDC", 6, 1000000 * 10**6);
        console.log("Mock USDC deployed at:", address(mockUSDC));
        
        ERC20Mock mockWETH = new ERC20Mock("Mock WETH", "WETH", 18, 1000 * 10**18);
        console.log("Mock WETH deployed at:", address(mockWETH));
        
        ERC20Mock mockDAI = new ERC20Mock("Mock DAI", "DAI", 18, 1000000 * 10**18);
        console.log("Mock DAI deployed at:", address(mockDAI));
        
        ERC20Mock mockUNI = new ERC20Mock("Mock UNI", "UNI", 18, 100000 * 10**18);
        console.log("Mock UNI deployed at:", address(mockUNI));
    }
    
    /*
        Logs deployment details to console after deploying the main contract.
        Shows chain info, addresses, and EIP-712 typehash info for integrations.
    */
    function logDeploymentInfo(address permitSwap, address router, address permit2) internal view {
        console.log("\n=== Deployment Summary ===");
        console.log("Chain ID:", block.chainid);
        console.log("Block number:", block.number);
        console.log("Deployer:", msg.sender);
        console.log("PermitSwapEIP712:", permitSwap);
        console.log("Uniswap V2 Router:", router);
        console.log("Permit2:", permit2);
        
        console.log("\n=== Integration Info ===");
        console.log("Contract name: PermitSwapEIP712");
        console.log("Contract version: 1");
        console.log("SWAP_REQUEST_TYPEHASH:");
        console.log("SwapRequest(address owner,address token,uint256 amountIn,uint256 amountOutMin,address[] path,address to,uint256 deadline,uint256 nonce)");
    }
}

/*
    DeployScript — General-purpose deployment script.
    Detects chain, chooses correct addresses, deploys PermitSwapEIP712, and optionally deploys mock tokens.
*/
contract DeployScript is DeployBase {
    function setUp() public {}

    function run() public {
        uint256 chainId = block.chainid; // Detect which network we’re on
        
        address routerAddress = getRouterAddress(chainId);
        address permit2Address = getPermit2Address(chainId);
        
        console.log("Deploying to chain ID:", chainId);
        console.log("Using router:", routerAddress);
        console.log("Using Permit2:", permit2Address);
        
        vm.startBroadcast(); // Foundry: start sending transactions
        
        PermitSwapEIP712 permitSwap = new PermitSwapEIP712(routerAddress, permit2Address);
        
        console.log("PermitSwapEIP712 deployed at:", address(permitSwap));
        
        // Deploy mock tokens only on local/test networks
        if (chainId == 31337 || chainId == 5 || chainId == 11155111) {
            deployMockTokens();
        }
        
        vm.stopBroadcast();
        
        logDeploymentInfo(address(permitSwap), routerAddress, permit2Address);
    }
}

/*
    DeployLocal — For local testing with Anvil.
    Uses dummy router/permit2 addresses and always deploys mock tokens.
*/
contract DeployLocal is DeployBase {
    function run() public {
        console.log("Deploying for local/anvil environment");
        
        vm.startBroadcast();
        
        address mockRouter = address(0x1234567890123456789012345678901234567890);
        address mockPermit2 = address(0);
        
        PermitSwapEIP712 permitSwap = new PermitSwapEIP712(mockRouter, mockPermit2);
        
        console.log("Local PermitSwapEIP712 deployed at:", address(permitSwap));
        
        deployMockTokens();
        
        vm.stopBroadcast();
        
        logDeploymentInfo(address(permitSwap), mockRouter, mockPermit2);
    }
}

/*
    DeployTestnet — For deploying to Goerli or Sepolia.
    Uses actual testnet router/permit2 addresses and deploys mock tokens for testing.
*/
contract DeployTestnet is DeployBase {
    function run() public {
        vm.startBroadcast();
        
        uint256 chainId = block.chainid;
        address router = getRouterAddress(chainId);
        address permit2 = getPermit2Address(chainId);
        
        console.log("Deploying to testnet, chain ID:", chainId);
        
        PermitSwapEIP712 permitSwap = new PermitSwapEIP712(router, permit2);
        
        console.log("Testnet PermitSwapEIP712 deployed at:", address(permitSwap));
        
        deployMockTokens();
        
        vm.stopBroadcast();
        
        logDeploymentInfo(address(permitSwap), router, permit2);
    }
}

/*
    DeployMainnet — For deploying to Ethereum Mainnet.
    Will revert if run on the wrong chain to prevent accidental deployment.
*/
contract DeployMainnet is DeployBase {
    function run() public {
        require(block.chainid == 1, "This script is only for mainnet");
        
        vm.startBroadcast();
        
        PermitSwapEIP712 permitSwap = new PermitSwapEIP712(
            UNISWAP_V2_ROUTER_MAINNET,
            PERMIT2_MAINNET
        );
        
        console.log("Mainnet PermitSwapEIP712 deployed at:", address(permitSwap));
        
        vm.stopBroadcast();
        
        logDeploymentInfo(address(permitSwap), UNISWAP_V2_ROUTER_MAINNET, PERMIT2_MAINNET);
    }
}

Solidity
////////////////////////////////////////////////////
// FOR DEPLOYMENT///////////////////////////
// SPDX-License-Identifier: MIT
// pragma solidity ^0.8.17;

// import "forge-std/Script.sol";
// import "../src/PermitSwapEIP712.sol";

// contract Deploy is Script {
//     function run() external {
//         vm.startBroadcast();
        
//         address router = 0x7a250d5630B4cF539739dF2C5dAcb4c659F2488D;
//         address permit2 = 0x000000000022D473030F116dDEE9F6B43aC78BA3;
        
//         PermitSwapEIP712 permitSwap = new PermitSwapEIP712(router, permit2);
        
//         console.log("PermitSwapEIP712 deployed to:", address(permitSwap));
//         console.log("Router address:", router);
//         console.log("Permit2 address:", permit2);
        
//         vm.stopBroadcast();
//     }
// }