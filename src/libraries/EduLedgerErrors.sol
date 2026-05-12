// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title EduLedger Custom Errors
/// @author Maheshwaran
/// @notice Shared custom errors used by the EduLedgerNFT marketplace contract
/// @dev Kept in a separate file to improve readability, gas efficiency, and audit review flow
library EduLedgerErrors {
    /// @notice Thrown when a zero price is provided for minting or listing updates
    error InvalidPrice();

    /// @notice Thrown when a token ID is zero or has not been minted
    error InvalidTokenId();

    /// @notice Thrown when the caller is not the current owner of the NFT
    error NotTokenOwner();

    /// @notice Thrown when the buyer does not send exactly the listed price
    error IncorrectPayment();

    /// @notice Thrown when the current NFT owner attempts to buy their own NFT
    error SelfPurchaseNotAllowed();

    /// @notice Thrown when the NFT listing has already been sold
    error AlreadySold();

    /// @notice Thrown when native CELO transfer to owner or creator fails
    error TransferFailed();
}
