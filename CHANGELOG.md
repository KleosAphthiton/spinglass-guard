# Changelog

## Unreleased

- Added `test/GuardBoundaries.t.sol` (14 tests): H_WARN/H_CRIT exact edges, dust boundary, spin cap, twap==0 fail-safe, spot==0, spot<twap, huge-value overflow, window rollover edges.
- Added `ERC4626_ZeroShares` revert in `_deposit` to block first-depositor donation/rounding-to-zero.
- Added `test/ERC4626Hardening.t.sol` (4 tests): donation attack, previewWithdraw rounding up, multi-small-deposit drift, redeem-all.
- Added `test/ReentrancyAndNoAdmin.t.sol` (3 tests): reentrant token during transferFrom; selector checks confirming no owner/pause/upgrade/setters.

## v0.2.0 (in progress)
- Added Lean-ready formal specification (FORMAL_SPEC.md) with invariants and transition lemmas.
- Added SpinGlassActionGuard + IGuardAction adapter surface for ERC-4626 / v4 hook / EVK HookTarget hosts.
- Added fuzz/invariant suites for guard spins/cooling/dust/critical/window and ERC-4626 round-trip.
- Added script/forkguard_report.sh (sanitized benchmark report generator) and script/monitor_guard.py.
- Added integration notes (docs/UNISWAP_V4_INTEGRATION.md, docs/EULER_EVK_INTEGRATION.md) and SERVICES.md.

## v0.1.0
- Core SpinGlassGuard (2-variable coupled stress guard), ERC-4626 adapter, presets, deploy script,
  lo0p mainnet-fork benchmark, threat model, litepaper, integration guide.
