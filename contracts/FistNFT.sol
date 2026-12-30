// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transferFrom(address from, address to, uint256 value) external returns (bool);
    function transfer(address to, uint256 value) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

interface IERC721Receiver {
    function onERC721Received(address operator, address from, uint256 tokenId, bytes calldata data)
        external
        returns (bytes4);
}

/// @title Fist Test NFT
/// @notice Testnet practice NFT. Minting costs a fixed amount of FIST.
/// @dev Plain ERC-721 (no enumerable extension). Fixed max supply,
///      no hidden mint, no blacklist, no transfer tax.
contract FistNFT {
    string public name = "Fist Test NFT";
    string public symbol = "FNFT";

    IERC20 public immutable paymentToken; // FIST
    uint256 public immutable mintPrice; // in FIST smallest unit (18 decimals)
    uint256 public constant MAX_SUPPLY = 1000;
    uint256 public totalSupply;
    address public owner;
    string private _baseURI;

    mapping(uint256 => address) private _owners;
    mapping(address => uint256) private _balances;
    mapping(uint256 => address) private _tokenApprovals;
    mapping(address => mapping(address => bool)) private _operatorApprovals;

    event Transfer(address indexed from, address indexed to, uint256 indexed tokenId);
    event Approval(address indexed owner, address indexed approved, uint256 indexed tokenId);
    event ApprovalForAll(address indexed owner, address indexed operator, bool approved);
    event Minted(address indexed minter, uint256 indexed tokenId, uint256 pricePaid);

    constructor(address fistToken, uint256 priceInFist, string memory baseURI_) {
        require(fistToken != address(0), "token is zero address");
        paymentToken = IERC20(fistToken);
        mintPrice = priceInFist;
        _baseURI = baseURI_;
        owner = msg.sender;
    }

    // ---------- Mint ----------

    /// @notice Mint one NFT. Caller must first approve this contract
    ///         to spend mintPrice FIST.
    function mint() external returns (uint256 tokenId) {
        require(totalSupply < MAX_SUPPLY, "sold out");
        tokenId = totalSupply + 1;
        totalSupply = tokenId;
        _owners[tokenId] = msg.sender;
        _balances[msg.sender] += 1;
        emit Transfer(address(0), msg.sender, tokenId);

        require(
            paymentToken.transferFrom(msg.sender, address(this), mintPrice),
            "FIST payment failed"
        );
        emit Minted(msg.sender, tokenId, mintPrice);
    }

    /// @notice Owner withdraws collected FIST.
    function withdrawFist() external {
        require(msg.sender == owner, "not owner");
        uint256 amount = paymentToken.balanceOf(address(this));
        require(amount > 0, "nothing to withdraw");
        require(paymentToken.transfer(owner, amount), "withdraw failed");
    }

    function setBaseURI(string calldata baseURI_) external {
        require(msg.sender == owner, "not owner");
        _baseURI = baseURI_;
    }

    // ---------- ERC-721 views ----------

    function balanceOf(address account) external view returns (uint256) {
        require(account != address(0), "zero address");
        return _balances[account];
    }

    function ownerOf(uint256 tokenId) public view returns (address) {
        address tokenOwner = _owners[tokenId];
        require(tokenOwner != address(0), "token does not exist");
        return tokenOwner;
    }

    function tokenURI(uint256 tokenId) external view returns (string memory) {
        ownerOf(tokenId);
        return string(abi.encodePacked(_baseURI, _toString(tokenId), ".json"));
    }

    function getApproved(uint256 tokenId) external view returns (address) {
        ownerOf(tokenId);
        return _tokenApprovals[tokenId];
    }

    function isApprovedForAll(address account, address operator) external view returns (bool) {
        return _operatorApprovals[account][operator];
    }

    function supportsInterface(bytes4 interfaceId) external pure returns (bool) {
        return interfaceId == 0x01ffc9a7 // ERC-165
            || interfaceId == 0x80ac58cd // ERC-721
            || interfaceId == 0x5b5e139f; // ERC-721 Metadata
    }

    // ---------- ERC-721 approvals & transfers ----------

    function approve(address to, uint256 tokenId) external {
        address tokenOwner = ownerOf(tokenId);
        require(to != tokenOwner, "approve to current owner");
        require(
            msg.sender == tokenOwner || _operatorApprovals[tokenOwner][msg.sender],
            "not authorized"
        );
        _tokenApprovals[tokenId] = to;
        emit Approval(tokenOwner, to, tokenId);
    }

    function setApprovalForAll(address operator, bool approved) external {
        require(operator != msg.sender, "approve to self");
        _operatorApprovals[msg.sender][operator] = approved;
        emit ApprovalForAll(msg.sender, operator, approved);
    }

    function transferFrom(address from, address to, uint256 tokenId) public {
        require(_isAuthorized(from, msg.sender, tokenId), "not authorized");
        _transfer(from, to, tokenId);
    }

    function safeTransferFrom(address from, address to, uint256 tokenId) external {
        safeTransferFrom(from, to, tokenId, "");
    }

    function safeTransferFrom(address from, address to, uint256 tokenId, bytes memory data) public {
        transferFrom(from, to, tokenId);
        if (to.code.length > 0) {
            require(
                IERC721Receiver(to).onERC721Received(msg.sender, from, tokenId, data)
                    == IERC721Receiver.onERC721Received.selector,
                "receiver rejected"
            );
        }
    }

    function _isAuthorized(address from, address spender, uint256 tokenId)
        internal
        view
        returns (bool)
    {
        address tokenOwner = ownerOf(tokenId);
        require(from == tokenOwner, "from is not owner");
        return spender == tokenOwner
            || _tokenApprovals[tokenId] == spender
            || _operatorApprovals[tokenOwner][spender];
    }

    function _transfer(address from, address to, uint256 tokenId) internal {
        require(to != address(0), "transfer to zero address");
        _tokenApprovals[tokenId] = address(0);
        _balances[from] -= 1;
        _balances[to] += 1;
        _owners[tokenId] = to;
        emit Transfer(from, to, tokenId);
    }

    function _toString(uint256 value) internal pure returns (string memory) {
        if (value == 0) return "0";
        uint256 temp = value;
        uint256 digits;
        while (temp != 0) {
            digits++;
            temp /= 10;
        }
        bytes memory buffer = new bytes(digits);
        while (value != 0) {
            digits--;
            buffer[digits] = bytes1(uint8(48 + (value % 10)));
            value /= 10;
        }
        return string(buffer);
    }
}
