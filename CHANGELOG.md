# Changelog

## v0.2.0 (in progress)
- Added Lean-ready formal specification (FORMAL_SPEC.md) with invariants and transition lemmas.
- Added SpinGlassActionGuard + IGuardAction adapter surface for ERC-4626 / v4 hook / EVK HookTarget hosts.
- Added fuzz/invariant suites for guard spins/cooling/dust/critical/window and ERC-4626 round-trip.
- Added script/forkguard_report.sh (sanitized benchmark report generator) and script/monitor_guard.py.
- Added integration notes (docs/UNISWAP_V4_INTEGRATION.md, docs/EULER_EVK_INTEGRATION.md) and SERVICES.md.

## v0.1.0
- Core SpinGlassGuard (2-variable coupled stress guard), ERC-4626 adapter, presets, deploy script,
  lo0p mainnet-fork benchmark, threat model, litepaper, integration guide.
