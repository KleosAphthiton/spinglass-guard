// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {SpinGlassERC4626Vault, IERC20Asset} from "./SpinGlassERC4626Vault.sol";
import {SpinGlassGuard, IOracleSource} from "./SpinGlassGuard.sol";
import {SpinGlassPresets} from "./SpinGlassPresets.sol";

/// @notice Concrete ERC-4626 vault initialized from a SpinGlassPresets.GuardConfig.
contract SpinGlassPresetVault is SpinGlassERC4626Vault {
    constructor(
        IERC20Asset asset_,
        IOracleSource oracle_,
        SpinGlassPresets.GuardConfig memory c
    )
        SpinGlassERC4626Vault(
            asset_,
            oracle_,
            c.j11,
            c.j12,
            c.j22,
            c.h1,
            c.h2,
            c.hWarn,
            c.hCrit,
            c.coolingK,
            c.dustThreshold,
            c.window,
            c.emaAlpha,
            c.minBaseline,
            c.initialBaseline,
            c.baseLimitMult
        )
    {}
}
