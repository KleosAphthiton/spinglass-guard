# SpinGlassGuard: Coupled-State Runtime Defense for DeFi Protocols

**Status:** V1 Prototype (2-variable)  
**Repository:** github.com/KleosAphthiton/spinglass-guard  
**License:** MIT (no warranty)

---

## 1. Abstract

DeFi protocols lose funds in single-transaction exploits because existing defenses are either static (pre-deployment audits) or binary (pause switches that freeze all users). SpinGlassGuard is a runtime defense module that couples critical protocol state variables into a stress energy function `H`. As deviations diverge from baseline, the guard applies graduated outflow throttling; at critical stress, high-risk state transitions revert atomically inside the same transaction. V1 is tested on a mainnet fork against the real lo0p LendingHookV2 exploit (block 26,637,448), blocking a 62 ETH borrow that succeeds without the guard.

---

## 2. Problem & Threat Model

Single-block exploits (flash-loan oracle manipulation, exact-output fee bypasses, same-block self-liquidation) complete before a second transaction can respond.

Existing approaches fail along three axes:
1. **Static audits** catch known patterns before deployment, not zero-day runtime state anomalies.
2. **Off-chain monitors and circuit breakers** rely on external bots to detect and submit a pause transaction, which can be front-run or delayed by congestion.
3. **Binary pause switches** lock out legitimate retail users whenever triggered, creating a governance and griefing dilemma.

SpinGlassGuard targets **single-transaction coupled state manipulation**: attacks where pushing one variable (e.g., spot price) enables an immediate drain of another (e.g., ETH outflow) within a single block or rolling window.

---

## 3. Mechanism (V1: 2-Variable Coupled Lattice)

### State variables (non-negative WAD spins)

Instead of signed deviations (where pushing one variable up and another down could lower energy), V1 defines non-negative stress spins:

- `s1`: oracle spot vs. TWAP price divergence = `|spot - twap| / twap`
- `s2`: net outflow velocity vs. EMA baseline = `max(0, netOutflow - baseline) / baseline`

Both are capped at `MAX_SPIN = 10e18` (1000% deviation) and denominated in WAD (`1e18`).

### Coupled stress energy

~~~
H = J11*s1^2 + 2*J12*s1*s2 + J22*s2^2 + H1*s1 + H2*s2
~~~

With positive couplings (`J_ij > 0`), a shock in one variable propagates across coupled neighbors simultaneously. Immutable parameters bake `J` and `h` into bytecode (zero runtime SLOADs).

### Graduated cooling

Energy maps to an inverse cooling factor `C` in `[0, 1e18]`:

~~~
C = 1.0                              if H < H_warn
C = exp(-k * (H - H_warn) / span)    if H_warn <= H < H_crit
C = 0                                if H >= H_crit
~~~

- **Normal (`H < H_warn`):** full base outflow limit.
- **Cooling (`H_warn <= H < H_crit`):** single-tx outflow limit scales by `C` (`effectiveLimit = baseLimit * C`). Small user transactions remain open while large outflows are throttled.
- **Crystallized (`H >= H_crit`):** high-risk outflow reverts atomically with `SpinGlass_Crystallized`.

### Stateless recompute and implicit relaxation

V1 does **not** store `H` or run a per-block decay loop. `H` is recomputed from live state on each protected action. When the rolling window rolls over, the EMA baseline updates toward recent net outflow and the window counters reset. Thermal relaxation is implicit: as spot price mean-reverts and window outflow clears, `H` returns to 0 without admin intervention.

### Anti-griefing properties

- **Dust bypass:** withdrawals `<= DUST_THRESHOLD` skip the guard and accumulate raw outflow (small users are never locked out).
- **Deposits exempt:** deposits increase safety and reduce net outflow (`windowWithdrawn - windowDeposited`). Deposit-then-withdraw cycles net to ~0 and cannot cheaply pump `s2`.
- **No stateful energy injection:** spam in the same block cannot stack stored energy.

---

## 4. Mainnet Fork Benchmark

**Target exploit:** lo0p LendingHookV2 (Uniswap v4 hook), December 2026 (~96.26 ETH drained on mainnet; attacker netted ~19.19 ETH after repaying Aave capital).  
**Fork block:** `26,637,448` (parent of the deploy + pump buy).  
**RPC requirement:** archive Ethereum RPC.  
**Test file:** `test/Lo0pForkGuard.t.sol`.

### Results

| Scenario | Result | Observed Values |
|---|---|---|
| `test_01_NoGuard_BorrowDrains` (no guard) | PASS | Exact-output pump (672,000 LOOP) → spot shifted from 20,022.56 to 3,124.13 WAD → borrow returned **62 ETH** |
| `test_02_GuardBlocksBorrow` (guard enabled) | PASS | `s1 = 0.844e18` (84.4% divergence), `s2 = 10e18` (capped for 60 ETH borrow vs 5 ETH baseline), `H = 127.13e18 >= H_CRIT (2e18)`, `cooling = 0`, `checkOutflow(60 ether)` reverted |

### Benchmark notes

- The deployed hook bytecode on mainnet is immutable, so the fork test reproduces the real Uniswap v4 PoolManager swap, real LOOP token, and real borrow path, then exercises the exact `_beforeWithdraw(60 ether)` check a guard-integrated hook would run before transferring ETH.
- On the normal path (`test_01_NormalDepositWithdraw` in the mock vault suite), guard overhead is ~89,529 gas for a guarded withdrawal (including cold state reads and window update).

---

## 5. Physics Framing (Honest Note)

The name is inspired by statistical mechanics and lattice hardening, not a claim of a frustrated disordered spin glass.

- A formal spin glass requires quenched disorder and conflicting couplings producing many metastable states.
- V1 uses a small **positive-definite coupling lattice** (ferromagnetic hardening / vitrification analogy): coupled stress increases monotonically with deviations, and "cooling" tightens outflow constraints as energy rises.
- Calling this a **coupled-state stress guard with graduated throttling** is technically accurate; "spin-glass-inspired lattice guard" is the conceptual shorthand.

---

## 6. Scope & Limitations

**In scope:**
- Single-transaction oracle manipulation coupled with outflow spikes.
- Single-block / rolling-window net outflow velocity spikes.

**Out of scope (see `THREAT_MODEL.md`):**
- Private key / admin compromise, governance attacks, reentrancy, logic bugs in the host protocol.
- Slow multi-block dust drains.
- Manipulation of the TWAP source itself (assumes TWAP lags > 1 block and is honest).
- Guarantee of security: this is one defense-in-depth layer, not a replacement for audits.

**V1 trade-offs:**
- No admin break-glass in V1. A false positive cannot be manually cleared until the window relaxes; production deployments should decide on an optional timelocked override.
- Configuration (`J_ij`, `H_warn`, `H_crit`, `EMA_ALPHA`, `DUST_THRESHOLD`, baseline) must be calibrated to the host protocol's normal outflow profile.

---

## 7. Roadmap

1. **ERC-4626 and Uniswap v4 hook adapters:** drop-in reference implementations beyond `MockVaultWithGuard`.
2. **4-variable lattice:** add liquidity reserve delta and borrow utilization delta with sparse coupling.
3. **Fork benchmark suite:** replay multiple historical exploit classes (oracle manipulation, exact-output bypass, outflow drains).
4. **Calibration tooling:** script to derive baseline and thresholds from on-chain historical outflow.
5. **Optional timelocked break-glass:** documented trust trade-off for production protocols.

---

## 8. Integration Summary

A host vault or lending contract:
1. Inherits `SpinGlassGuard` (or calls a guard instance).
2. Calls `_beforeWithdraw(amount)` before any outflow transfer or borrow.
3. Calls `_afterDeposit(amount)` after deposits.
4. Uses `previewOutflow(amount)` off-chain or in monitoring to inspect `(energy, s1, s2, cooling)` before submitting transactions.

No custody, no admin key, no TVL fee cut in V1.
