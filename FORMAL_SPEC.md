# SpinGlassGuard — Formal Specification (Lean-ready, v0.2.0)

This document specifies the state machine and invariant bounds of `SpinGlassGuard` V0.1/V0.2
so a Lean-verified vault team can formalize them alongside vault invariants.
It is a mathematical specification, not a completed machine-checked proof.

## 1. Notation and Units

- `WAD = 10^18`.
- Prices and amounts are unsigned integers in WAD unless noted.
- Spins `s1, s2 : Nat` are non-negative WAD values, capped at `MAX_SPIN = 10 * WAD`.
- `ORACLE.spotPrice()` and `ORACLE.twapPrice()` return `Nat` (WAD).
- Immutable configuration: `J11, J12, J22, H1, H2, H_WARN, H_CRIT, COOLING_K,
  DUST_THRESHOLD, WINDOW, EMA_ALPHA, MIN_BASELINE, BASE_LIMIT_MULT : Nat`.
- Mutable state: `windowStart : Nat` (block number), `windowWithdrawn, windowDeposited : Nat`,
  `baselineOutflow : Nat`.

## 2. Constructor preconditions

- `oracle != 0`
- `H_CRIT > H_WARN`
- `WINDOW > 0`
- `EMA_ALPHA <= WAD`
- `MIN_BASELINE > 0`
- `baselineOutflow = initialBaseline == 0 ? MIN_BASELINE : initialBaseline`
- `windowStart = block.number`

## 3. Pure helper functions

### 3.1 Spins

Given `netOutflow : Nat`:

- `s1 = min(MAX_SPIN, if twap == 0 then MAX_SPIN else |spot - twap| * WAD / twap)`
- `base = max(baselineOutflow, MIN_BASELINE)`
- `s2 = min(MAX_SPIN, if netOutflow > base then (netOutflow - base) * WAD / base else 0)`

Rounding: `mulWad` and `divWad` floor unless noted.

### 3.2 Stress energy

`H = J11*s1^2 + 2*J12*s1*s2 + J22*s2^2 + H1*s1 + H2*s2` (WAD math via `mulWad`).

### 3.3 Cooling factor

- `H < H_WARN  => C = WAD`
- `H >= H_CRIT => C = 0`
- otherwise: `x = (H - H_WARN) * WAD / (H_CRIT - H_WARN)`; `C = exp(-COOLING_K * x)` via Solady `expWad`.

### 3.4 Effective outflow limit

`baseLimit = mulWad(max(baselineOutflow, MIN_BASELINE), BASE_LIMIT_MULT)`
`effectiveLimit = mulWad(baseLimit, C)`

## 4. State transitions

### 4.1 `_beforeWithdraw(amount)`

1. If `amount <= DUST_THRESHOLD`: roll window if due; `windowWithdrawn += amount`; return (no revert).
2. Roll window if due.
3. `projectedWithdrawn = windowWithdrawn + amount`.
4. `netOutflow = projectedWithdrawn > windowDeposited ? projectedWithdrawn - windowDeposited : 0`.
5. Compute `(s1, s2)`, `H`, `C`, `effectiveLimit`.
6. If `H >= H_CRIT`: emit `EnergySpike`; revert `SpinGlass_Crystallized(H, H_CRIT)`.
7. If `amount > effectiveLimit`: emit `EnergySpike`; revert `SpinGlass_Throttled(amount, effectiveLimit, C)`.
8. If `H >= H_WARN`: emit `LatticeCooled`.
9. `windowWithdrawn = projectedWithdrawn`.

### 4.2 `_afterDeposit(amount)`

1. Roll window if due.
2. `windowDeposited += amount`.

### 4.3 Window rollover `_rollWindowIfNeeded()`

If `block.number >= windowStart + WINDOW`:

- `net = windowWithdrawn > windowDeposited ? windowWithdrawn - windowDeposited : 0`
- `baselineOutflow = max(MIN_BASELINE, mulWad(EMA_ALPHA, net) + mulWad(WAD - EMA_ALPHA, baselineOutflow))`
- emit `ThermalRelaxed`
- `windowStart = block.number; windowWithdrawn = 0; windowDeposited = 0`

## 5. Safety invariants (candidate Lean lemmas)

Assuming `J11, J12, J22, H1, H2 >= 0`:

- I1 (spin bounds): `0 <= s1 <= MAX_SPIN` and `0 <= s2 <= MAX_SPIN`.
- I2 (energy non-negative): `H >= 0`.
- I3 (monotonicity in spins): if `s1' >= s1` and `s2' >= s2` then `H' >= H`.
- I4 (cooling range): `0 <= C <= WAD`.
- I5 (crystallized): `H >= H_CRIT => C = 0`, and any non-dust `_beforeWithdraw` reverts `SpinGlass_Crystallized`.
- I6 (normal): `H < H_WARN => C = WAD` and `effectiveLimit = baseLimit`.
- I7 (throttle cap): non-dust outflow `amount` succeeds only if `amount <= effectiveLimit`.
- I8 (dust bypass): `amount <= DUST_THRESHOLD => _beforeWithdraw(amount)` does not revert due to guard.
- I9 (deposit exemption): `_afterDeposit` never reverts due to guard and never calls `_beforeWithdraw`.
- I10 (net-outflow netting): deposit-then-withdraw with `withdrawn <= deposited` yields `netOutflow = 0`.
- I11 (window relaxation): after rollover, `windowWithdrawn = windowDeposited = 0` and `baselineOutflow >= MIN_BASELINE`.

## 6. Trust assumptions and out-of-scope

- Oracle TWAP is honest and lags by more than one block; `twap == 0` fails safe (`s1 = MAX_SPIN`).
- Guard targets single-block oracle/outflow manipulation; slow multi-block drains are out of scope.
- Host-protocol bugs, private key/admin compromise, governance attacks, reentrancy in the host,
  and oracle manipulation at the TWAP layer are out of scope.
- No admin break-glass in V1; optional timelocked override is a production trade-off.
- `expWad`, `mulWad`, `divWad` semantics follow the pinned Solady version.

## 7. Host integration obligations (ERC-4626 / v4 hook / EVK HookTarget)

- Call `_beforeWithdraw(amount)` before any asset transfer or share burn on outflow paths.
- Call `_afterDeposit(amount)` after accounting updates on deposits.
- Do not call `_beforeWithdraw` on deposits.
- Check ERC-20 `transfer`/`transferFrom` return values.
- Update accounting before external calls (CEI), as implemented in `SpinGlassERC4626Vault`.
