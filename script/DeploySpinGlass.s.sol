// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Script.sol";
import {IERC20Asset} from "../src/SpinGlassERC4626Vault.sol";
import {IOracleSource} from "../src/SpinGlassGuard.sol";
import {SpinGlassPresets} from "../src/SpinGlassPresets.sol";
import {SpinGlassPresetVault} from "../src/SpinGlassPresetVault.sol";

/// @notice Deploys a preset-guarded ERC-4626 vault.
/// Usage:
///   ASSET=0x... ORACLE=0x... PRESET=small forge script script/DeploySpinGlass.s.sol --rpc-url $RPC_URL --broadcast
contract DeploySpinGlass is Script {
    function run() external returns (SpinGlassPresetVault vault) {
        IERC20Asset asset = IERC20Asset(vm.envAddress("ASSET"));
        IOracleSource oracle = IOracleSource(vm.envAddress("ORACLE"));
        string memory preset = vm.envOr("PRESET", string("small"));

        SpinGlassPresets.GuardConfig memory cfg;
        if (keccak256(bytes(preset)) == keccak256("small")) {
            cfg = SpinGlassPresets.smallVault();
        } else if (keccak256(bytes(preset)) == keccak256("medium")) {
            cfg = SpinGlassPresets.mediumLending();
        } else {
            cfg = SpinGlassPresets.lo0pBenchmark();
        }

        vm.startBroadcast();
        vault = new SpinGlassPresetVault(asset, oracle, cfg);
        vm.stopBroadcast();
    }
}
