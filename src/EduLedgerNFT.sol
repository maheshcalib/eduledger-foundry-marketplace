// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {ERC721URIStorage} from "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import {ERC721} from "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {EduLedgerErrors} from "./libraries/EduLedgerErrors.sol";

/// @title EduLedger Academic NFT Marketplace
/// @author Maheshwaran
/// @notice Allows creators to mint academic materials as ERC721 NFTs and sell them peer-to-peer using CELO
/// @dev Uses OpenZeppelin ERC721URIStorage and Ownable. Platform fee is fixed at 10% in basis points.
contract EduLedgerNFT is ERC721URIStorage, Ownable {
    /*//////////////////////////////////////////////////////////////
                                EVENTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Emitted when a new academic material NFT is minted and listed
    /// @param tokenId Newly minted token ID
    /// @param creator Address that minted the NFT
    /// @param tokenURI Metadata URI attached to the NFT
    /// @param price Initial listing price in native CELO units
    event MaterialMinted(uint256 indexed tokenId, address indexed creator, string tokenURI, uint256 price);

    /// @notice Emitted when the owner updates the listing price
    /// @param tokenId NFT token ID whose listing was updated
    /// @param oldPrice Previous listing price
    /// @param newPrice Updated listing price
    event ListingUpdated(uint256 indexed tokenId, uint256 oldPrice, uint256 newPrice);

    /// @notice Emitted when a listed academic material NFT is purchased
    /// @param tokenId Purchased NFT token ID
    /// @param buyer Address that purchased the NFT
    /// @param creator Original creator who receives the creator payout
    /// @param price Total purchase price paid by the buyer
    /// @param platformFee Amount paid to the contract owner as platform fee
    /// @param creatorAmount Amount paid to the original creator
    event MaterialPurchased(
        uint256 indexed tokenId,
        address indexed buyer,
        address indexed creator,
        uint256 price,
        uint256 platformFee,
        uint256 creatorAmount
    );

    /*//////////////////////////////////////////////////////////////
                                STRUCTS
    //////////////////////////////////////////////////////////////*/

    /// @notice Marketplace listing information for a minted academic material NFT
    /// @param creator Original creator of the NFT and recipient of creator payout
    /// @param price Listing price in native CELO units
    /// @param sold Whether the NFT has already been purchased through the marketplace
    struct Listing {
        address creator;
        uint256 price;
        bool sold;
    }

    /*//////////////////////////////////////////////////////////////
                            CONSTANTS & STORAGE
    //////////////////////////////////////////////////////////////*/

    /// @notice Platform fee in basis points. 1,000 basis points equals 10%.
    uint96 public constant PLATFORM_FEE_BPS = 1_000;

    /// @notice Denominator used for basis point calculations
    uint96 public constant BPS_DENOMINATOR = 10_000;

    /// @notice Next token ID to be minted. Token IDs start from 1.
    uint256 private s_nextTokenId = 1;

    /// @notice Stores listing details for each minted token ID
    mapping(uint256 tokenId => Listing listing) public listings;

    /*//////////////////////////////////////////////////////////////
                              CONSTRUCTOR
    //////////////////////////////////////////////////////////////*/

    /// @notice Initializes the ERC721 collection and sets the deployer as contract owner
    constructor() ERC721("EduLedger Academic Materials", "EDUL") Ownable(msg.sender) {}

    /*//////////////////////////////////////////////////////////////
                            EXTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Mints a new academic material NFT and creates a marketplace listing
    /// @dev Token IDs auto-increment from 1. The NFT is minted to msg.sender.
    /// @param tokenURI Metadata URI for the academic material NFT
    /// @param price Listing price in native CELO units
    /// @return tokenId Newly minted token ID
    function mintMaterial(string memory tokenURI, uint256 price) external returns (uint256 tokenId) {
        if (price == 0) revert EduLedgerErrors.InvalidPrice();

        tokenId = s_nextTokenId++;

        _safeMint(msg.sender, tokenId);
        _setTokenURI(tokenId, tokenURI);

        listings[tokenId] = Listing({creator: msg.sender, price: price, sold: false});

        emit MaterialMinted(tokenId, msg.sender, tokenURI, price);
    }

    /// @notice Updates the listing price for an unsold NFT
    /// @dev Only the current NFT owner can update the price. Sold listings cannot be updated.
    /// @param tokenId NFT token ID to update
    /// @param newPrice Updated listing price in native CELO units
    function updateListing(uint256 tokenId, uint256 newPrice) external {
        _validateToken(tokenId);

        if (ownerOf(tokenId) != msg.sender) {
            revert EduLedgerErrors.NotTokenOwner();
        }
        if (newPrice == 0) revert EduLedgerErrors.InvalidPrice();

        Listing storage listing = listings[tokenId];
        if (listing.sold) revert EduLedgerErrors.AlreadySold();

        uint256 oldPrice = listing.price;
        listing.price = newPrice;

        emit ListingUpdated(tokenId, oldPrice, newPrice);
    }

    /// @notice Purchases a listed academic material NFT
    /// @dev Buyer must send exactly the listing price. Payment is split 10% to platform owner and 90% to original creator.
    /// @param tokenId NFT token ID to purchase
    function purchaseMaterial(uint256 tokenId) external payable {
        _validateToken(tokenId);

        Listing storage listing = listings[tokenId];
        if (listing.sold) revert EduLedgerErrors.AlreadySold();

        address seller = ownerOf(tokenId);
        if (seller == msg.sender) {
            revert EduLedgerErrors.SelfPurchaseNotAllowed();
        }
        if (msg.value != listing.price) {
            revert EduLedgerErrors.IncorrectPayment();
        }

        listing.sold = true;

        uint256 platformFee = (listing.price * PLATFORM_FEE_BPS) / BPS_DENOMINATOR;
        uint256 creatorAmount = listing.price - platformFee;

        _payout(payable(owner()), platformFee);
        _payout(payable(listing.creator), creatorAmount);

        _transfer(seller, msg.sender, tokenId);

        emit MaterialPurchased(tokenId, msg.sender, listing.creator, listing.price, platformFee, creatorAmount);
    }

    /*//////////////////////////////////////////////////////////////
                                VIEWS
    //////////////////////////////////////////////////////////////*/

    /// @notice Returns the next token ID that will be minted
    /// @return nextTokenId Next available token ID
    function getNextTokenId() external view returns (uint256 nextTokenId) {
        return s_nextTokenId;
    }

    /*//////////////////////////////////////////////////////////////
                            INTERNAL FUNCTIONS
    //////////////////////////////////////////////////////////////*/

    /// @notice Validates whether a token ID has been minted
    /// @dev Reverts for zero token ID or token IDs greater than or equal to s_nextTokenId
    /// @param tokenId NFT token ID to validate
    function _validateToken(uint256 tokenId) internal view {
        if (tokenId == 0 || tokenId >= s_nextTokenId) {
            revert EduLedgerErrors.InvalidTokenId();
        }
    }

    /// @notice Sends native CELO to a recipient
    /// @dev Uses call instead of transfer to avoid gas stipend issues
    /// @param recipient Address receiving CELO
    /// @param amount Amount of CELO to send
    function _payout(address payable recipient, uint256 amount) internal {
        (bool success,) = recipient.call{value: amount}("");
        if (!success) revert EduLedgerErrors.TransferFailed();
    }
}
