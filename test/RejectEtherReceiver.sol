// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {EduLedgerNFT} from "../src/EduLedgerNFT.sol";

/// @title RejectEtherReceiver
/// @notice Test helper contract that rejects native CELO transfers
/// @dev Used to cover failed payout branches during Forge tests
contract RejectEtherReceiver {
    /// @notice Always reverts when native CELO is received
    receive() external payable {
        revert("REJECT_NATIVE_TRANSFER");
    }

    /// @notice Mints an EduLedger NFT from this contract address
    /// @param nft EduLedgerNFT contract instance
    /// @param tokenURI Metadata URI to mint
    /// @param price Listing price
    /// @return tokenId Minted token ID
    function mintAsCreator(EduLedgerNFT nft, string calldata tokenURI, uint256 price)
        external
        returns (uint256 tokenId)
    {
        tokenId = nft.mintMaterial(tokenURI, price);
    }
}
