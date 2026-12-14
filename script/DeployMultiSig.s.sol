
// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {MultiSig} from "../src/MultiSig.sol";

contract DeployMultiSig is Script {
    function run() external returns (MultiSig) {
        // Read owner addresses from environment
        address owner1 = vm.envAddress("OWNER1");
        address owner2 = vm.envAddress("OWNER2");
        address owner3 = vm.envAddress("OWNER3");

        // Read required confirmations
        uint256 requiredConfirmations = vm.envUint("REQUIRED_CONFIRMATIONS");

        // Create owners array
        address[] memory owners = new address[](3);

        owners[0] = owner1;
        owners[1] = owner2;
        owners[2] = owner3;

        // Deployment wallet private key
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        vm.startBroadcast(deployerPrivateKey);

        MultiSig multisig = new MultiSig(
            owners,
            requiredConfirmations
        );

        vm.stopBroadcast();

        return multisig;
    }
}
