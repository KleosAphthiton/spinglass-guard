# Euler EVK Integration Notes (skeleton, v0.2.0)

Two integration paths are possible. Verify current Euler EVK interfaces before production.

## Option A — ERC-4626 vault adapter

Use `SpinGlassERC4626Vault` (or `SpinGlassPresetVault`) as the vault base and call
`_beforeWithdraw(assets)` before transfers/burns and `_afterDeposit(assets)` after deposits.
This is implemented and tested in the repo.

## Option B — EVK HookTarget-style external check

Deploy `SpinGlassActionGuard` and have a `HookTarget` (see `euler-xyz/evk-periphery`)
call `beforeOutflow(amount)` before an operation that can release assets or increase borrow,
and `afterInflow(amount)` after deposits/repayments.

- Confirm the exact `HookTarget` check interface and selector set for your EVK version.
- Confirm gas budgets and which operations (`borrow`, `withdraw`, `liquidate`, `pullDebt`) you want gated.
- Keep guard parameters calibrated to the vault/market baseline, not a global default.

## Scope

Runtime oracle/outflow throttling complementing EVK/vault logic. Not an audit replacement;
no custody, no admin keys.
