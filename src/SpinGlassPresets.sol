// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @title SpinGlassPresets
/// @notice Ready-to-use configuration presets for SpinGlassGuard / SpinGlassERC4626Vault.
///         All values are WAD (1e18 = 1.0) unless noted otherwise.
library SpinGlassPresets {
    struct GuardConfig {
        uint256 j11;
        uint256 j12;
        uint256 j22;
        uint256 h1;
        uint256 h2;
        uint256 hWarn;
        uint256 hCrit;
        uint256 coolingK;
        uint256 dustThreshold;
        uint256 window;          // in blocks
        uint256 emaAlpha;        // WAD fraction
        uint256 minBaseline;     // wei (asset units)
        uint256 initialBaseline; // wei (asset units)
        uint256 baseLimitMult;   // WAD multiplier of baseline
    }

    /// @notice Small pool (< 50 ETH TVL): 5 ETH baseline, 0.1 ETH dust bypass.
    function smallVault() internal pure returns (GuardConfig memory c) {
        c = GuardConfig({
            j11: 5e18,
            j12: 1e18,
            j22: 1e18,
            h1: 2e18,
            h2: 0.5e18,
            hWarn: 0.5e18,
            hCrit: 2e18,
            coolingK: 5e18,
            dustThreshold: 0.1e18,
            window: 100,
            emaAlpha: 0.2e18,
            minBaseline: 1e18,
            initialBaseline: 5e18,
            baseLimitMult: 2e18
        });
    }

    /// @notice Mid-size lending pool (50-500 ETH): 50 ETH baseline, 1 ETH dust bypass.
    function mediumLending() internal pure returns (GuardConfig memory c) {
        c = GuardConfig({
            j11: 5e18,
            j12: 1e18,
            j22: 2e18,
            h1: 2e18,
            h2: 1e18,
            hWarn: 1e18,
            hCrit: 4e18,
            coolingK: 5e18,
            dustThreshold: 1e18,
            window: 100,
            emaAlpha: 0.2e18,
            minBaseline: 10e18,
            initialBaseline: 50e18,
            baseLimitMult: 2e18
        });
    }

    /// @notice Exact preset used in the lo0p mainnet-fork benchmark (5 ETH baseline, 1 ETH floor).
    function lo0pBenchmark() internal pure returns (GuardConfig memory c) {
        c = GuardConfig({
            j11: 5e18,
            j12: 1e18,
            j22: 1e18,
            h1: 2e18,
            h2: 0.5e18,
            hWarn: 0.5e18,
            hCrit: 2e18,
            coolingK: 5e18,
            dustThreshold: 1e18,
            window: 100,
            emaAlpha: 0.2e18,
            minBaseline: 1e18,
            initialBaseline: 5e18,
            baseLimitMult: 2e18
        });
    }
}
