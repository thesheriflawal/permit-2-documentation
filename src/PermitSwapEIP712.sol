// SPDX-License-Identifier: MIT
pragma solidity ^0.8.17;

import "./interfaces/IERC20.sol";
import "./interfaces/IUniswapV2Router02.sol";
import "./interfaces/IPermit2.sol";


// The library just takes the digital signature of the message hash, then figure out which address signed it. [THIS IS: SIGNATURE RECOVERY].
// This is gas efficient because the user signs off-chain(so, no gas is spent yet). On chain, the smart contractt just checks if the signature is truly from the signer.
library ECDSA {
    function recover(bytes32 hash, bytes memory signature) internal pure returns (address) {
        // Making sure the signature is 65bytes
        require(signature.length == 65, "ECDSA: invalid signature length");
        
        // When someone signs a transaction on metamask, it uses ECDSA with the secp256k1 curve
        // ECDSA is like a lock and key math system
        // lock = private key; key = public key...
        // ECDSA generates r & s which come from a specific point on the elliptic curve based on the hash
        // where the v comes in is it tells Ethereum which one of the two keys produced the siignature. without v, you couldn't recover the signer's address on-chain.
        bytes32 r;
        bytes32 s;
        uint8 v;
        
        // assembly is pulling r,s,v out of the 65byte signature blob. solidity doesn't store bytes diriectly, it has a length  prefix, that is what assembly is extracting from the signature blob (the 0x20...)..
        assembly {
            r := mload(add(signature, 0x20))
            s := mload(add(signature, 0x40))
            v := byte(0, mload(add(signature, 0x60)))
        }
        
        // some signing tools require v as 0 or 1, instead of 27/28. this fixes that then checks if v is valid.
        if (v < 27) {
            v += 27;
        }
        
        require(v == 27 || v == 28, "ECDSA: invalid v");
        
        // ecrecover is a solidity function that takes the hash v,r,s and return the Ethereum address that created the signature.
        address signer = ecrecover(hash, v, r, s);
        // if the ecrecover should return address (0), that means the signature was invalid
        require(signer != address(0), "ECDSA: invalid signature");
        
        return signer;
    }
}

// This EIPBase abstract contract implements domain seperator and hashTYpedDataV4 to ensure that there is no cross-contract reply attacks.
abstract contract EIP712Base {
    bytes32 private immutable _CACHED_DOMAIN_SEPARATOR; //domain separator is the extra metadata so the signature can't be reused iin a diifferent contract or chain
    uint256 private immutable _CACHED_CHAIN_ID;
    address private immutable _CACHED_THIS;

    bytes32 private immutable _HASHED_NAME; // hashed name of the contract ("PermitSwapEIP712")
    bytes32 private immutable _HASHED_VERSION; //hashed version ("1s")
    bytes32 private immutable _TYPE_HASH; //hash of the EIP712 domain struct

    constructor(string memory name, string memory version) {
        _HASHED_NAME = keccak256(bytes(name));
        _HASHED_VERSION = keccak256(bytes(version));
        _TYPE_HASH = keccak256("EIP712Domain(string name,string version,uint256 chainId,address verifyingContract)");
        _CACHED_CHAIN_ID = block.chainid;
        _CACHED_THIS = address(this);
        _CACHED_DOMAIN_SEPARATOR = _buildDomainSeparator(_TYPE_HASH, _HASHED_NAME, _HASHED_VERSION);
    }

    // this makes the domain seperator hash that the eip requires
    function _buildDomainSeparator(bytes32 typeHash, bytes32 nameHash, bytes32 versionHash) private view returns (bytes32) {
        return keccak256(abi.encode(
            typeHash, 
            nameHash, 
            versionHash, 
            block.chainid, 
            address(this)
        ));
    }

    // if the chain IID and the contact address haven't changed, then return cached domain deparator, else, rebuid it fresh
    function _domainSeparatorV4() internal view returns (bytes32) {
        if (block.chainid == _CACHED_CHAIN_ID && address(this) == _CACHED_THIS) {
            return _CACHED_DOMAIN_SEPARATOR;
        } else {
            return _buildDomainSeparator(_TYPE_HASH, _HASHED_NAME, _HASHED_VERSION);
        }
    }

    // Creates final message hash that the user signs in EIP721. without thiiis  combiination, a signed message can be replayed.
    function _hashTypedDataV4(bytes32 structHash) internal view returns (bytes32) {
        return keccak256(abi.encodePacked(
            "\x19\x01", 
            _domainSeparatorV4(), 
            structHash
        ));
    }
}

// this contract basically allows someone sign a swap request off-chain and allow someone else execute it on-chain without needing to send their own transaction.
contract PermitSwapEIP712 is EIP712Base {
    using ECDSA for bytes32;

    bytes32 public constant SWAP_REQUEST_TYPEHASH = keccak256(
        "SwapRequest(address owner,address token,uint256 amountIn,uint256 amountOutMin,address[] path,address to,uint256 deadline,uint256 nonce)"
    );

    IUniswapV2Router02 public immutable router;
    IPermit2 public immutable permit2;

    mapping(address => uint256) public nonces;

    event SwapExecuted(
        address indexed owner,
        address indexed token,
        uint256 amountIn,
        uint256 amountOutMin,
        address to,
        uint256 nonce
    );

    // calls the EIP712Base constructor and version so we have a fixed EIP domain...
    constructor(address _router, address _permit2) EIP712Base("PermitSwapEIP712", "1") {
        // ensures that the router is not zero address (else, it is invalid)
        require(_router != address(0), "Invalid router address");
        // stores the uniswap router address and the permit2 contract address
        router = IUniswapV2Router02(_router);
        permit2 = IPermit2(_permit2);
    }

    // returns the current nonce for a specific user so that each signature can't be reused.
    function getNonce(address owner) external view returns (uint256) {
        return nonces[owner];
    }

    // it creates a hash of the swap path, pack all the swap request parameters into a struct
    // this is the exact hash that user signs off-chain and later get verified on chain
    function getSwapRequestHash(
        address owner,
        address token,
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline,
        uint256 nonce
    ) public view returns (bytes32) {
        bytes32 pathHash = keccak256(abi.encodePacked(path));

        bytes32 structHash = keccak256(
            abi.encode(
                SWAP_REQUEST_TYPEHASH,
                owner,
                token,
                amountIn,
                amountOutMin,
                pathHash,
                to,
                deadline,
                nonce
            )
        );
        
        return _hashTypedDataV4(structHash);
    }

    // It executes a uniswap token swap if there is a valid off-chain signature from the token owner
    // it checks if the swap request hasn't expiered.
    // check the swap path is valid and starts with the input token
    // after verification, it pulls the token from the owner using transferFrom and approve the router to spend those tokens.
    function executeSignedSwap(
        address owner,
        address token,
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline,
        uint256 nonce,
        bytes calldata signature
    ) external {
        require(block.timestamp <= deadline, "Deadline exceeded");
        require(path.length >= 2, "Invalid path");
        require(path[0] == token, "Path must start with input token");

        {
            bytes32 digest = getSwapRequestHash(owner, token, amountIn, amountOutMin, path, to, deadline, nonce);
            address signer = ECDSA.recover(digest, signature);
            require(signer == owner, "Invalid signature");
            require(nonce == nonces[owner], "Invalid nonce");
            nonces[owner]++;
        }

        require(IERC20(token).transferFrom(owner, address(this), amountIn), "Transfer failed");
        require(IERC20(token).approve(address(router), amountIn), "Approval failed");
        router.swapExactTokensForTokens(amountIn, amountOutMin, path, to, deadline);

        emit SwapExecuted(owner, token, amountIn, amountOutMin, to, nonce);
    }

    // it uses permiit2 to pull tokens instead of requiriinig transferFrom approval
    function executeSignedSwapWithPermit2(
        address owner,
        address token,
        uint256 amountIn,
        uint256 amountOutMin,
        address[] calldata path,
        address to,
        uint256 deadline,
        uint256 nonce,
        bytes calldata signature,
        IPermit2.PermitTransferFrom calldata permit,
        bytes calldata permitSignature
    ) external {
        require(address(permit2) != address(0), "Permit2 not configured");
        require(block.timestamp <= deadline, "Deadline exceeded");
        require(path.length >= 2, "Invalid path");
        require(path[0] == token, "Path must start with input token");

        {
            bytes32 digest = getSwapRequestHash(owner, token, amountIn, amountOutMin, path, to, deadline, nonce);
            address signer = ECDSA.recover(digest, signature);
            require(signer == owner, "Invalid signature");
            require(nonce == nonces[owner], "Invalid nonce");
            nonces[owner]++;
        }

        permit2.permitTransferFrom(
            permit,
            IPermit2.SignatureTransferDetails({
                to: address(this),
                requestedAmount: amountIn
            }),
            owner,
            permitSignature
        );

        require(IERC20(token).approve(address(router), amountIn), "Approval failed");
        router.swapExactTokensForTokens(amountIn, amountOutMin, path, to, deadline);

        emit SwapExecuted(owner, token, amountIn, amountOutMin, to, nonce);
    }

    // emergency functioin to pull toknens from the contract
    // restricted so only the contract itself can call it
    function emergencyWithdraw(address token, uint256 amount, address recipient) external {
        require(msg.sender == address(this), "Only contract can call"); 
        require(IERC20(token).transfer(recipient, amount), "Transfer failed");
    }
}