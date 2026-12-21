# Threat Model & Scope

## What this module is designed to stop

- **Single-transaction oracle manipulation** — flash-loan-induced spot/TWAP divergence that drains a vault before a second transaction can react.
- **Single-block outflow velocity spikes** — net outflow within a rolling window far above EMA baseline.
- **Combined coupled shocks** — an attacker manipulating both price and outflow simultaneously, where the coupling term (`J12 · s1 · s2`) amplifies the stress score.

## What this module is NOT

- **Not a guarantee of security.** It's one layer in a defense-in-depth stack.
- **Not a replacement for audits.** It catches a narrow class of runtime anomalies; static/logic bugs are out of scope.
- **Not protection against:**
  - Private key compromise / admin key leaks
  - Governance attacks
  - Reentrancy or arithmetic bugs
  - Slow multi-block drains (dust attacks)
  - Off-chain / social engineering attacks
  - Oracle manipulation at the TWAP layer itself (assumes TWAP is honest and lags > 1 block)
  - Upgradeable proxy or storage collision bugs
  - MEV/sandwich on small trades

## Trust assumptions

- **TWAP source is honest** and resists manipulation within the manipulation window used by the guard.
- **The guard's config parameters are set correctly** for the protocol's normal behavior (EMA alpha, thresholds, baseline, dust threshold, window length). Misconfiguration can cause false throttling.
- **The implementing vault uses the guard correctly** — calls `_beforeWithdraw` before state changes and `_afterDeposit` after deposits, in the right order.
- **No admin override exists in V1.** This is intentional for the prototype, but it also means a false positive cannot be manually reset except by waiting for the window rollover. Production protocols will want to decide whether to add a timelocked override.

## Griefing properties

- **Dust bypass**: withdrawals <= `DUST_THRESHOLD` skip the guard entirely -> small users are never locked out.
- **Deposits exempt + net outflow accounting**: deposit-then-withdraw cycles net to ~0, so an attacker can't pump `s2` cheaply.
- **No per-block energy injection**: `H` is recomputed from live state on every call (not stored/incremented), so spam in the same block doesn't stack.
- **Window rollover on demand**: the baseline relaxes on the first transaction after `WINDOW` blocks, so recovery doesn't require a keeper.

## Failure modes to watch

1. **Over-throttling** — if `H_warn` / `H_crit` / `EMA_ALPHA` are set too tight, legitimate large withdrawals will be blocked. Mitigation: calibrate against historical outflow data of the target protocol before deployment.
2. **Under-throttling** — if couplings are too small or thresholds too loose, the guard won't fire on real attacks. Mitigation: fork-test against historical exploits and tune.
3. **False positive DoS** — if `DUST_THRESHOLD` is too low, an attacker can grind with small withdrawals; if too high, real drains might slip under it. Set based on the protocol's normal user sizes.
4. **Broken oracle** — `twap == 0` is treated as maximum divergence (`s1 = MAX_SPIN`), which will crystallize the guard. This is fail-safe but means a zeroed oracle freezes withdrawals until fixed.

## Post-incident response

If a protocol integrated the guard and was drained anyway:

1. Publish the transaction and confirm whether the guard fired, throttled, or missed.
2. Compare against this scope doc — was the attack vector in scope?
3. If in scope and it missed: publish a post-mortem with what was missed and ship the fix.
4. If out of scope: state it plainly, link to this document.
