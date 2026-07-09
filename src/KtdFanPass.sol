// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";

/// @title KTD Fan Pass
/// @notice ERC-721 membership pass for KIDZ THESE DAYS. Testnet only.
contract KtdFanPass is ERC721, Ownable {
    uint256 public constant MAX_SUPPLY = 100;
    uint256 public price = 0.01 ether;
    uint256 public totalMinted;

    string private constant TOKEN_URI = "https://ktd.example/metadata.json";

    error InsufficientPayment();
    error SupplyCapReached();
    error WithdrawFailed();

    constructor() ERC721("KTD Fan Pass", "KTDFP") Ownable(msg.sender) {}

    function mint() external payable {
        if (msg.value < price) revert InsufficientPayment();
        if (totalMinted >= MAX_SUPPLY) revert SupplyCapReached();

        totalMinted++;
        _safeMint(msg.sender, totalMinted);
    }

    function tokenURI(uint256 tokenId) public view override returns (string memory) {
        _requireOwned(tokenId);
        return TOKEN_URI;
    }

    function hasPass(address user) external view returns (bool) {
        return balanceOf(user) > 0;
    }

    function withdraw() external onlyOwner {
        uint256 balance = address(this).balance;
        (bool success, ) = owner().call{value: balance}("");
        if (!success) revert WithdrawFailed();
    }
}
