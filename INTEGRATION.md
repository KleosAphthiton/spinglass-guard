# Integration Guide

This guide shows how a DeFi vault or lending pool integrates SpinGlassGuard V1.

## What you need

1. A deployed `IOracleSource` returning:
   - `spotPrice()` — current instant price (WAD)
   - `twapPrice()` — lagged reference price (WAD, must lag > 1 block)
2. Your normal outflow baseline in asset units (e.g., ETH or USDC).
3. A choice of preset from `src/SpinGlassPresets.sol`.

## Option A — Use the ERC-4626 adapter

Inherit `SpinGlassERC4626Vault` and pass the preset values to the constructor, or deploy `SpinGlassPresetVault` directly.

~~~solidity
import {SpinGlassPresetVault} from "src/SpinGlassPresetVault.sol";
import {SpinGlassPresets} from "src/SpinGlassPresets.sol";
import {IOracleSource} from "src/SpinGlassGuard.sol";
import {IERC20Asset} from "src/SpinGlassERC4626Vault.sol";

SpinGlassPresets.GuardConfig memory cfg = SpinGlassPresets.smallVault();
SpinGlassPresetVault vault = new SpinGlassPresetVault(
    IERC20Asset(ASSET),
    IOracleSource(ORACLE),
    cfg
);
~~~

Deposits are exempt. `withdraw()` and `redeem()` call `_beforeWithdraw(assets)` before burning shares or transferring assets.

## Option B — Integrate into an existing vault or lending hook

Inherit `SpinGlassGuard` and call the hooks at the right points:

~~~solidity
contract MyVault is SpinGlassGuard {
    function deposit(uint256 amount) external {
        // pull assets from user
        _afterDeposit(amount);
    }

    function withdraw(uint256 amount) external {
        _beforeWithdraw(amount); // reverts or throttles if stressed
        // burn shares and transfer assets
    }
}
~~~

Rules:
- Call `_beforeWithdraw(amount)` before any outflow (withdraw, borrow, swap out).
- Call `_afterDeposit(amount)` after deposits/mints.
- Do **not** call `_beforeWithdraw` on deposits — deposits reduce net outflow.
- Keep `asset.transfer` / `transferFrom` return values checked.

## Option C — Deploy from script

~~~bash
ASSET=0x... ORACLE=0x... PRESET=small \
forge script script/DeploySpinGlass.s.sol --rpc-url $RPC_URL --broadcast
~~~

Presets:
- `small` — < 50 ETH baseline (5 ETH baseline, 0.1 ETH dust bypass)
- `medium` — 50–500 ETH baseline (50 ETH baseline, 1 ETH dust bypass)
- `lo0p` — exact preset used in the mainnet-fork benchmark

## Calibration checklist

Before putting this in front of live TVL:

1. **Measure normal outflow:** median and 95th percentile net outflow over the last 30 days.
2. **Set `initialBaseline`** to median daily/period outflow in asset units.
3. **Set `minBaseline`** to ~20% of `initialBaseline` so quiet periods don't trigger false alarms.
4. **Set `dustThreshold`** to the size of a typical retail withdrawal so small users skip the guard.
5. **Tune `H_warn` and `H_crit`** by running `previewOutflow(amount)` against historical transactions.
6. **Verify `twapPrice()`** cannot be manipulated within a single block (lag > 1 block).

## Monitoring

`previewOutflow(amount)` and `currentEnergy()` are view functions. Call them off-chain every block to see:
- `energy` — current stress score
- `s1` — price divergence
- `s2` — outflow velocity
- `cooling` — active throttle factor (1e18 = normal, 0 = crystallized)

## What NOT to expect

- No admin override in V1 — a false positive clears when the window rolls over or price returns to baseline.
- Not protection against private-key leaks, governance attacks, reentrancy bugs, or logic errors in your contract.
- Not a replacement for a smart-contract audit.
