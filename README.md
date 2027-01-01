# SpinGlassGuard

Runtime defense module for DeFi protocols. Replaces binary `pause()` switches with **graduated cooling**: as coupled state variables diverge from baseline, outflows are dynamically throttled; at critical stress, high-risk state transitions revert atomically inside the same transaction.

Status: **V1 prototype**. Not audited. Not a security guarantee. See [THREAT_MODEL.md](./THREAT_MODEL.md).

## The problem

Binary circuit breakers (`pause()`) stop everybody — including legitimate users. Off-chain monitoring bots can be front-run or delayed by block congestion. Static audits miss zero-day logic bugs. Single-block flash-loan exploits drain protocols before a second transaction can react.

## The approach (V1, 2-variable)

Two normalized state deviations are tracked:

- `s1`: oracle spot vs. TWAP price divergence
- `s2`: net outflow velocity vs. EMA baseline (within a rolling window)

They're coupled in an energy function:

~~~
H = J11·s1² + 2·J12·s1·s2 + J22·s2² + H1·s1 + H2·s2
~~~

`H` maps to a cooling factor `C = exp(-k · (H - H_warn) / (H_crit - H_warn))` in `[0, 1e18]`:

- `H < H_warn` → `C = 1.0`, normal operation
- `H_warn ≤ H < H_crit` → throttled single-tx outflow limit = `baseLimit · C`
- `H ≥ H_crit` → revert atomically (crystallized)

Thermal relaxation is **implicit**: no stored `H`, no per-block decay loop. `H` is recomputed from live state; the EMA baseline updates on window rollover.

## Design properties

- **Stateless recompute** — no SSTORE per tx for a stored energy value
- **Non-negative spins** — signed deviations would allow one-up-one-down moves to lower `H`; V1 fixes this by construction
- **Deposits exempt** — depositing increases safety and reduces net outflow, so an attacker cannot pump `s2` by cycling funds
- **Dust bypass** — withdrawals ≤ `DUST_THRESHOLD` skip the guard; small users are never locked out
- **No custody, no admin, no TVL cut** — this is a software module, not an underwriter

## Test results

`forge test -vv`, 5 tests passing:

| Test | Result | Notes |
|---|---|---|
| `test_01_NormalDepositWithdraw` | PASS | Guarded withdraw: **89,529 gas** |
| `test_02_FlashLoanShock_BlocksDrain` | PASS | `SpinGlass_Crystallized(5e18, 2e18)` |
| `test_02b_ModerateShock_Throttles` | PASS | limit 71.34 / 100, cooling 0.0357 |
| `test_03_GriefingResistance` | PASS | 100 dust withdrawals + deposit cycle → no DoS |
| `test_04_ThermalRelaxation` | PASS | 0.5e18 → 0 after window rollover |

## Repo layout

~~~
src/SpinGlassGuard.sol        — abstract guard module
src/MockVaultWithGuard.sol    — minimal vault integration demo
test/SpinGlassGuard.t.sol     — Foundry test suite
THREAT_MODEL.md               — scope, assumptions, limitations
~~~

## Known limitations

- Slow dust drains are out of scope (guard targets single-block state manipulation)
- Requires an honest TWAP layer (assumes TWAP lags > 1 block)
- No admin break-glass in V1 (adding one is a trust trade-off)
- `expWad` from Solady requires a recent version; pin in `foundry.toml`
- EIP-7265 is a draft; this is a standalone module, not a conformance claim

## Next

- Fork-test against a real historical oracle-manipulation exploit (mainnet fork)
- Add a timelocked admin override path (opt-in)
- Expand to 4 coupled variables (borrow utilization, liquidity reserve ratio)
- Publish a litepaper with the fork benchmarks

## License

MIT

## Mainnet Fork Benchmark (real exploit)

`test/Lo0pForkGuard.t.sol` replays the **lo0p LendingHookV2** price-manipulation drain on a mainnet fork at block **26,637,448** against the real Uniswap v4 PoolManager and LOOP token.

- **Without guard:** exact-output pump (672,000 LOOP) → borrow **62 ETH** from the pool (`test_01_NoGuard_BorrowDrains` PASS).
- **With guard:** the same pump pushes `s1 = 0.844e18` (84.4% price divergence), `s2 = 10e18` (capped outflow spin for 60 ETH against a 5 ETH baseline), coupled energy `H = 127.13e18` (above `H_CRIT = 2e18`), cooling factor drops to `0`, and the 60 ETH outflow reverts atomically (`test_02_GuardBlocksBorrow` PASS).

Run with your own archive RPC:

```bash
echo 'MAINNET_RPC_URL=<your-archive-rpc>' > .env
forge test --match-contract Lo0pForkGuardTest -vv
```

## Packaging / Integration

- `src/SpinGlassERC4626Vault.sol` — drop-in ERC-4626 vault adapter
- `src/SpinGlassPresets.sol` — ready-to-use guard config presets
- `src/SpinGlassPresetVault.sol` — concrete preset-initialized vault
- `script/DeploySpinGlass.s.sol` — Foundry deployment script
- `INTEGRATION.md` — integration and calibration guide
- `LITEPAPER.md` — V1 technical litepaper

## v0.2.0 Hardening / Formal-Ready Package

- `FORMAL_SPEC.md` — Lean-ready state machine, spin/energy/cooling bounds and transition lemmas
- `src/adapters/SpinGlassActionGuard.sol` — concrete adapter surface (`beforeOutflow` / `afterInflow`)
- `test/SpinGlassInvariant.t.sol` + `test/ERC4626GuardFuzz.t.sol` — fuzz/invariant suites
- `script/forkguard_report.sh` — sanitized benchmark report generator (`benchmarks/guard_report.md`)
- `script/monitor_guard.py` — off-chain stress monitor (`cast call` based)
- `docs/UNISWAP_V4_INTEGRATION.md`, `docs/EULER_EVK_INTEGRATION.md`
- `SERVICES.md` — scoped fixed-fee USDC micro-gigs
