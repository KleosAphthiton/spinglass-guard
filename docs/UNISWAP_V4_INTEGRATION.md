# Uniswap v4 Hook Integration Notes (skeleton, v0.2.0)

SpinGlassGuard does not import v4-periphery/v4-core interfaces in the core package
(to keep the core auditable and dependency-free). Host hooks inherit or call the guard.

## Recommended pattern

1. Deploy `SpinGlassActionGuard` (or inherit `SpinGlassGuard`) with a pool-specific oracle:
   - `spotPrice()` from the pool's slot0 price converted to WAD
   - `twapPrice()` from an external TWAP feed lagging > 1 block
2. In the hook callback where pool liquidity can exit or be borrowed:
   - call `IGuardAction.beforeOutflow(amount)` before state changes / token transfers
   - call `IGuardAction.afterInflow(amount)` after deposits/inflows
3. Never call `beforeOutflow` on deposits.
4. Keep dust threshold calibrated to typical retail swap size.
5. Verify current `IHooks` / hook callback interfaces against the v4 version you target.

## Scope

The guard throttles/reverts outflow anomalies by oracle divergence and net outflow velocity.
It is not a replacement for hook logic review, access control review, or a full audit.
