// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {EduLedgerNFT} from "../src/EduLedgerNFT.sol";
import {EduLedgerErrors} from "../src/libraries/EduLedgerErrors.sol";
import {RejectEtherReceiver} from "./RejectEtherReceiver.sol";

/// @title EduLedgerNFT Foundry Test Suite
/// @author Maheshwaran
/// @notice Coverage-focused tests for the EduLedger academic NFT marketplace
/// @dev Covers minting, listing updates, purchase flow, invalid IDs, events, custom errors, and payout failure branches
contract EduLedgerNFTTest is Test {
    EduLedgerNFT internal nft;

    address internal owner = address(0xA11CE);
    address internal creator = address(0xC0FFEE);
    address internal buyer = address(0xB0B);
    address internal stranger = address(0xBAD);

    string internal constant URI_1 = "ipfs://material-1";
    uint256 internal constant PRICE = 10 ether;

    event MaterialMinted(uint256 indexed tokenId, address indexed creator, string tokenURI, uint256 price);

    event ListingUpdated(uint256 indexed tokenId, uint256 oldPrice, uint256 newPrice);

    event MaterialPurchased(
        uint256 indexed tokenId,
        address indexed buyer,
        address indexed creator,
        uint256 price,
        uint256 platformFee,
        uint256 creatorAmount
    );

    function setUp() public {
        vm.prank(owner);
        nft = new EduLedgerNFT();

        vm.deal(owner, 100 ether);
        vm.deal(creator, 100 ether);
        vm.deal(buyer, 100 ether);
        vm.deal(stranger, 100 ether);
    }

    function _mintDefault() internal returns (uint256 tokenId) {
        vm.prank(creator);
        tokenId = nft.mintMaterial(URI_1, PRICE);
    }

    function testInitialState() public view {
        assertEq(nft.name(), "EduLedger Academic Materials");
        assertEq(nft.symbol(), "EDUL");
        assertEq(nft.owner(), owner);
        assertEq(nft.getNextTokenId(), 1);
        assertEq(nft.PLATFORM_FEE_BPS(), 1_000);
        assertEq(nft.BPS_DENOMINATOR(), 10_000);
    }

    function testMintMaterialStoresTokenListingOwnerUriAndPrice() public {
        vm.expectEmit(true, true, false, true, address(nft));
        emit MaterialMinted(1, creator, URI_1, PRICE);

        vm.prank(creator);
        uint256 tokenId = nft.mintMaterial(URI_1, PRICE);

        assertEq(tokenId, 1);
        assertEq(nft.ownerOf(tokenId), creator);
        assertEq(nft.tokenURI(tokenId), URI_1);
        assertEq(nft.getNextTokenId(), 2);

        (address listedCreator, uint256 listedPrice, bool sold) = nft.listings(tokenId);

        assertEq(listedCreator, creator);
        assertEq(listedPrice, PRICE);
        assertFalse(sold);
    }

    function testMintMaterialAutoIncrementsTokenIds() public {
        vm.startPrank(creator);

        uint256 tokenId1 = nft.mintMaterial("ipfs://one", 1 ether);
        uint256 tokenId2 = nft.mintMaterial("ipfs://two", 2 ether);
        uint256 tokenId3 = nft.mintMaterial("ipfs://three", 3 ether);

        vm.stopPrank();

        assertEq(tokenId1, 1);
        assertEq(tokenId2, 2);
        assertEq(tokenId3, 3);
        assertEq(nft.getNextTokenId(), 4);
    }

    function testMintMaterialRevertsWhenPriceIsZero() public {
        vm.prank(creator);
        vm.expectRevert(EduLedgerErrors.InvalidPrice.selector);
        nft.mintMaterial(URI_1, 0);
    }

    function testTokenURIRevertsForNonExistentToken() public {
        vm.expectRevert();
        nft.tokenURI(999);
    }

    function testUpdateListingChangesPriceWhenCallerIsOwner() public {
        uint256 tokenId = _mintDefault();
        uint256 newPrice = 15 ether;

        vm.expectEmit(true, false, false, true, address(nft));
        emit ListingUpdated(tokenId, PRICE, newPrice);

        vm.prank(creator);
        nft.updateListing(tokenId, newPrice);

        (, uint256 listedPrice, bool sold) = nft.listings(tokenId);

        assertEq(listedPrice, newPrice);
        assertFalse(sold);
    }

    function testUpdateListingRevertsWhenCallerIsNotOwner() public {
        uint256 tokenId = _mintDefault();

        vm.prank(stranger);
        vm.expectRevert(EduLedgerErrors.NotTokenOwner.selector);
        nft.updateListing(tokenId, 15 ether);
    }

    function testUpdateListingRevertsWhenNewPriceIsZero() public {
        uint256 tokenId = _mintDefault();

        vm.prank(creator);
        vm.expectRevert(EduLedgerErrors.InvalidPrice.selector);
        nft.updateListing(tokenId, 0);
    }

    function testUpdateListingRevertsForTokenIdZero() public {
        vm.prank(creator);
        vm.expectRevert(EduLedgerErrors.InvalidTokenId.selector);
        nft.updateListing(0, 1 ether);
    }

    function testUpdateListingRevertsForNonExistentToken() public {
        vm.prank(creator);
        vm.expectRevert(EduLedgerErrors.InvalidTokenId.selector);
        nft.updateListing(999, 1 ether);
    }

    function testPurchaseMaterialTransfersNftAndSplitsFunds() public {
        uint256 tokenId = _mintDefault();

        uint256 ownerBalanceBefore = owner.balance;
        uint256 creatorBalanceBefore = creator.balance;
        uint256 buyerBalanceBefore = buyer.balance;

        uint256 platformFee = PRICE / 10;
        uint256 creatorAmount = PRICE - platformFee;

        vm.expectEmit(true, true, true, true, address(nft));
        emit MaterialPurchased(tokenId, buyer, creator, PRICE, platformFee, creatorAmount);

        vm.prank(buyer);
        nft.purchaseMaterial{value: PRICE}(tokenId);

        assertEq(nft.ownerOf(tokenId), buyer);
        assertEq(owner.balance, ownerBalanceBefore + platformFee);
        assertEq(creator.balance, creatorBalanceBefore + creatorAmount);
        assertEq(buyer.balance, buyerBalanceBefore - PRICE);

        (address listedCreator, uint256 listedPrice, bool sold) = nft.listings(tokenId);

        assertEq(listedCreator, creator);
        assertEq(listedPrice, PRICE);
        assertTrue(sold);
    }

    function testPurchaseMaterialUsesRoundedFeeForNonDivisiblePrice() public {
        uint256 price = 101 wei;

        vm.prank(creator);
        uint256 tokenId = nft.mintMaterial(URI_1, price);

        uint256 ownerBefore = owner.balance;
        uint256 creatorBefore = creator.balance;

        vm.prank(buyer);
        nft.purchaseMaterial{value: price}(tokenId);

        assertEq(owner.balance - ownerBefore, 10 wei);
        assertEq(creator.balance - creatorBefore, 91 wei);
    }

    function testPurchaseMaterialRevertsForWrongPaymentLow() public {
        uint256 tokenId = _mintDefault();

        vm.prank(buyer);
        vm.expectRevert(EduLedgerErrors.IncorrectPayment.selector);
        nft.purchaseMaterial{value: PRICE - 1}(tokenId);
    }

    function testPurchaseMaterialRevertsForWrongPaymentHigh() public {
        uint256 tokenId = _mintDefault();

        vm.prank(buyer);
        vm.expectRevert(EduLedgerErrors.IncorrectPayment.selector);
        nft.purchaseMaterial{value: PRICE + 1}(tokenId);
    }

    function testPurchaseMaterialRevertsForSelfPurchase() public {
        uint256 tokenId = _mintDefault();

        vm.prank(creator);
        vm.expectRevert(EduLedgerErrors.SelfPurchaseNotAllowed.selector);
        nft.purchaseMaterial{value: PRICE}(tokenId);
    }

    function testPurchaseMaterialRevertsWhenAlreadySold() public {
        uint256 tokenId = _mintDefault();

        vm.prank(buyer);
        nft.purchaseMaterial{value: PRICE}(tokenId);

        vm.prank(stranger);
        vm.expectRevert(EduLedgerErrors.AlreadySold.selector);
        nft.purchaseMaterial{value: PRICE}(tokenId);
    }

    function testPurchaseMaterialRevertsForTokenIdZero() public {
        vm.prank(buyer);
        vm.expectRevert(EduLedgerErrors.InvalidTokenId.selector);
        nft.purchaseMaterial{value: PRICE}(0);
    }

    function testPurchaseMaterialRevertsForNonExistentToken() public {
        vm.prank(buyer);
        vm.expectRevert(EduLedgerErrors.InvalidTokenId.selector);
        nft.purchaseMaterial{value: PRICE}(999);
    }

    function testUpdateListingRevertsAfterSoldBecauseBuyerIsOwnerButListingSold() public {
        uint256 tokenId = _mintDefault();

        vm.prank(buyer);
        nft.purchaseMaterial{value: PRICE}(tokenId);

        vm.prank(buyer);
        vm.expectRevert(EduLedgerErrors.AlreadySold.selector);
        nft.updateListing(tokenId, 20 ether);
    }

    function testCreatorCannotUpdateAfterSoldBecauseNoLongerOwner() public {
        uint256 tokenId = _mintDefault();

        vm.prank(buyer);
        nft.purchaseMaterial{value: PRICE}(tokenId);

        vm.prank(creator);
        vm.expectRevert(EduLedgerErrors.NotTokenOwner.selector);
        nft.updateListing(tokenId, 20 ether);
    }

    function testPurchaseMaterialRevertsWhenPlatformFeeTransferFails() public {
        RejectEtherReceiver rejectingOwner = new RejectEtherReceiver();

        vm.prank(address(rejectingOwner));
        EduLedgerNFT rejectingOwnerNft = new EduLedgerNFT();

        vm.deal(creator, 100 ether);
        vm.deal(buyer, 100 ether);

        vm.prank(creator);
        uint256 tokenId = rejectingOwnerNft.mintMaterial(URI_1, PRICE);

        vm.prank(buyer);
        vm.expectRevert(EduLedgerErrors.TransferFailed.selector);
        rejectingOwnerNft.purchaseMaterial{value: PRICE}(tokenId);
    }

    function testPurchaseMaterialRevertsWhenCreatorTransferFails() public {
        RejectEtherReceiver rejectingCreator = new RejectEtherReceiver();

        vm.deal(buyer, 100 ether);

        uint256 tokenId = rejectingCreator.mintAsCreator(nft, URI_1, PRICE);

        vm.prank(buyer);
        vm.expectRevert(EduLedgerErrors.TransferFailed.selector);
        nft.purchaseMaterial{value: PRICE}(tokenId);
    }
}
