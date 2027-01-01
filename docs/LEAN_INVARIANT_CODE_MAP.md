# Lean Invariant -> Code Map (v0.2.0)

Quick map for formalization alongside vault invariants.

- I1 spin bounds: `SpinGlassGuard._computeSpins` (`s1/s2` capped by `MAX_SPIN`)
- I2 energy non-negative: `_computeEnergy` (positive couplings/fields)
- I3 monotonicity: `_computeEnergy` polynomial terms
- I4 cooling range: `_coolingFactor` (`WAD` below warn, `expWad` between, `0` at/above crit)
- I5 crystallized revert: `_beforeWithdraw` -> `SpinGlass_Crystallized`
- I6 normal regime: `_coolingFactor` returns `WAD` when `energy < H_WARN`
- I7 throttle cap: `effectiveLimit = _wadMul(_baseOutflowLimit(), cooling)` and `amount > effectiveLimit`
- I8 dust bypass: `_beforeWithdraw` early branch `amount <= DUST_THRESHOLD`
- I9 deposit exemption: `_afterDeposit` has no revert path and never calls `_beforeWithdraw`
- I10 net-outflow netting: `projectedWithdrawn - windowDeposited` clamped to 0
- I11 window relaxation: `_rollWindowIfNeeded` resets window counters and EMA baseline
