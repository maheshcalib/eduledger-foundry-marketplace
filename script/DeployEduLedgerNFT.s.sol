// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {EduLedgerNFT} from "../src/EduLedgerNFT.sol";

/// @title EduLedgerNFT Deployment Script
/// @author Maheshwaran
/// @notice Deploys EduLedgerNFT to a configured network, including Celo Sepolia
/// @dev Reads PRIVATE_KEY from environment variables. Do not commit .env files.
contract DeployEduLedgerNFT is Script {
    /// @notice Deploys the EduLedgerNFT contract
    /// @return nft Deployed EduLedgerNFT contract instance
    function run() external returns (EduLedgerNFT nft) {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);
        nft = new EduLedgerNFT();
        vm.stopBroadcast();
    }
}
