// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script} from "forge-std/Script.sol";
import {MultiSigWallet} from "src/MultiSigWallet.sol";

contract DeployMultiSigWallet is Script {
    MultiSigWallet deployer;
    address OWNER1 = msg.sender;
    address OWNER2 = 0x4ab9F300852825f20f57556012C4E192a0B26087;
    address OWNER3 = 0x8a6843446334983E8BF1330934B71e01f751e099;
    address[] owners;

    function run() public returns (MultiSigWallet) {
        owners.push(OWNER1);
        owners.push(OWNER2);
        owners.push(OWNER3);

        vm.startBroadcast();
        deployer = new MultiSigWallet(owners);
        vm.stopBroadcast();

        return deployer;
    }
}
