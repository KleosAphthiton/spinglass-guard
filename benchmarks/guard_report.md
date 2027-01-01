# SpinGlassGuard v0.2 benchmark report

- Generated (UTC): 2027-01-01T12:46:30Z
- Git commit: b235903
- Command: forge test -vv

## Key benchmark lines

```text
Ran 3 tests for test/AdapterCallbackMocks.t.sol:AdapterCallbackMocksTest
[PASS] test_EVKHookTargetCheck_NormalAndCritical() (gas: 136242)
[PASS] test_V4HookCallback_CriticalRevertsNonDust() (gas: 86658)
[PASS] test_V4HookCallback_NormalAndInflow() (gas: 103747)
Suite result: ok. 3 passed; 0 failed; 0 skipped; finished in 11.71ms (1.58ms CPU time)
Ran 2 tests for test/SpinGlassERC4626Vault.t.sol:SpinGlassERC4626VaultTest
[PASS] test_ERC4626_DepositWithdraw() (gas: 253176)
[PASS] test_ERC4626_ShockBlocksWithdraw() (gas: 345488)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 11.85ms (1.74ms CPU time)
Ran 3 tests for test/ReentrancyAndNoAdmin.t.sol:ReentrancyAndNoAdminTest
[PASS] test_NoOwnerBackdoor() (gas: 791035)
[PASS] test_NoSettersOnGuard() (gas: 784780)
[PASS] test_ReentrantDepositNoAccountingCorruption() (gas: 239270)
Suite result: ok. 3 passed; 0 failed; 0 skipped; finished in 11.58ms (1.45ms CPU time)
Ran 4 tests for test/ERC4626Hardening.t.sol:ERC4626HardeningTest
[PASS] test_DonationAttack_ZeroSharesReverts() (gas: 226818)
[PASS] test_PreviewWithdraw_RoundsUp() (gas: 186440)
[PASS] test_RedeemAllSharesReturnsAllAssets() (gas: 218358)
[PASS] test_RoundingMultiSmallDeposits() (gas: 812402)
Suite result: ok. 4 passed; 0 failed; 0 skipped; finished in 12.66ms (2.51ms CPU time)
Ran 14 tests for test/GuardBoundaries.t.sol:GuardBoundariesTest
[PASS] test_CritBoundary_ExactHcritReverts() (gas: 83830)
[PASS] test_CritBoundary_JustBelowCritStillThrottles() (gas: 122077)
[PASS] test_DustBoundary_ExactBypass() (gas: 85487)
[PASS] test_DustBoundary_OneAboveReverts() (gas: 83715)
[PASS] test_Oracle_HugeValuesNoOverflow() (gas: 58655)
[PASS] test_Oracle_SpotBelowTwap() (gas: 56734)
[PASS] test_Oracle_SpotEqualsTwap() (gas: 53218)
[PASS] test_Oracle_SpotZero() (gas: 51648)
[PASS] test_Oracle_TwapZeroFailSafe() (gas: 51083)
[PASS] test_SpinCap_AtMaxSpinBoundary() (gas: 58293)
[PASS] test_SpinCap_ExceedsCapped() (gas: 58729)
[PASS] test_WarnBoundary_AtWarnStartsCooling() (gas: 56485)
[PASS] test_WindowRollover_BeforeBoundaryNoOp() (gas: 50967)
[PASS] test_WindowRollover_ExactBoundary() (gas: 53124)
Suite result: ok. 14 passed; 0 failed; 0 skipped; finished in 26.93ms (1.43ms CPU time)
Ran 2 tests for test/ERC4626GuardFuzz.t.sol:ERC4626GuardFuzzTest
[PASS] testFuzz_DepositWithdrawRoundTrip(uint256,uint256) (runs: 256, μ: 222454, ~: 228779)
[PASS] test_ShockBlocksWithdraw() (gas: 342558)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 46.84ms (36.94ms CPU time)
Ran 5 tests for test/SpinGlassGuard.t.sol:SpinGlassGuardTest
[PASS] test_01_NormalDepositWithdraw() (gas: 269593)
  gas used (normal withdraw, guard on): 89529
[PASS] test_02_FlashLoanShock_BlocksDrain() (gas: 357953)
[PASS] test_02b_ModerateShock_Throttles() (gas: 329076)
[PASS] test_03_GriefingResistance() (gas: 6173193)
[PASS] test_04_ThermalRelaxation() (gas: 427457)
Suite result: ok. 5 passed; 0 failed; 0 skipped; finished in 47.94ms (6.96ms CPU time)
Ran 6 tests for test/SpinGlassInvariant.t.sol:SpinGlassInvariantTest
[PASS] testFuzz_CoolingMonotoneWithDivergence(uint256) (runs: 256, μ: 182951, ~: 183032)
[PASS] testFuzz_CriticalRevertsNonDust(uint256,uint256) (runs: 256, μ: 125361, ~: 125461)
[PASS] testFuzz_DepositExemptUnderCritical(uint256) (runs: 256, μ: 106918, ~: 106834)
[PASS] testFuzz_DustBypassNeverReverts(uint256,uint256) (runs: 256, μ: 82825, ~: 83378)
[PASS] testFuzz_SpinBoundsAndCooling(uint256,uint256,uint256) (runs: 256, μ: 81715, ~: 81768)
[PASS] test_WindowRolloverResets() (gas: 174322)
Suite result: ok. 6 passed; 0 failed; 0 skipped; finished in 35.81ms (135.27ms CPU time)
Ran 2 tests for test/Lo0pForkGuard.t.sol:Lo0pForkGuardTest
[PASS] test_01_NoGuard_BorrowDrains() (gas: 845886)
  ETH borrowed (no guard): 62
[PASS] test_02_GuardBlocksBorrow() (gas: 585858)
  s1 raw WAD (price divergence): 843969460425388240
  s2 raw WAD (outflow velocity): 10000000000000000000
  energy raw WAD: 127128750380012146112
  cooling raw WAD: 0
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 898.85ms (2.26ms CPU time)
Ran 2 tests for test/Exploit2MoonwellForkGuard.t.sol:MoonwellForkGuardTest
[PASS] test_01_Moonwell_UnguardedLiquidationDrains() (gas: 2900632)
[PASS] test_02_GuardBlocksMoonwellOutflow() (gas: 226478)
  s1 raw WAD: 0
  s2 raw WAD: 10000000000000000000
  energy raw WAD: 105000000000000000000
  cooling raw WAD: 0
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 1.43s (5.13ms CPU time)
Ran 10 test suites in 1.43s (2.53s CPU time): 43 tests passed, 0 failed, 0 skipped (43 total tests)
```

## Full sanitized output

```text
No files changed, compilation skipped

Ran 3 tests for test/AdapterCallbackMocks.t.sol:AdapterCallbackMocksTest
[PASS] test_EVKHookTargetCheck_NormalAndCritical() (gas: 136242)
[PASS] test_V4HookCallback_CriticalRevertsNonDust() (gas: 86658)
[PASS] test_V4HookCallback_NormalAndInflow() (gas: 103747)
Suite result: ok. 3 passed; 0 failed; 0 skipped; finished in 11.71ms (1.58ms CPU time)

Ran 2 tests for test/SpinGlassERC4626Vault.t.sol:SpinGlassERC4626VaultTest
[PASS] test_ERC4626_DepositWithdraw() (gas: 253176)
[PASS] test_ERC4626_ShockBlocksWithdraw() (gas: 345488)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 11.85ms (1.74ms CPU time)

Ran 3 tests for test/ReentrancyAndNoAdmin.t.sol:ReentrancyAndNoAdminTest
[PASS] test_NoOwnerBackdoor() (gas: 791035)
[PASS] test_NoSettersOnGuard() (gas: 784780)
[PASS] test_ReentrantDepositNoAccountingCorruption() (gas: 239270)
Suite result: ok. 3 passed; 0 failed; 0 skipped; finished in 11.58ms (1.45ms CPU time)

Ran 4 tests for test/ERC4626Hardening.t.sol:ERC4626HardeningTest
[PASS] test_DonationAttack_ZeroSharesReverts() (gas: 226818)
[PASS] test_PreviewWithdraw_RoundsUp() (gas: 186440)
[PASS] test_RedeemAllSharesReturnsAllAssets() (gas: 218358)
[PASS] test_RoundingMultiSmallDeposits() (gas: 812402)
Suite result: ok. 4 passed; 0 failed; 0 skipped; finished in 12.66ms (2.51ms CPU time)

Ran 14 tests for test/GuardBoundaries.t.sol:GuardBoundariesTest
[PASS] test_CritBoundary_ExactHcritReverts() (gas: 83830)
[PASS] test_CritBoundary_JustBelowCritStillThrottles() (gas: 122077)
[PASS] test_DustBoundary_ExactBypass() (gas: 85487)
[PASS] test_DustBoundary_OneAboveReverts() (gas: 83715)
[PASS] test_Oracle_HugeValuesNoOverflow() (gas: 58655)
[PASS] test_Oracle_SpotBelowTwap() (gas: 56734)
[PASS] test_Oracle_SpotEqualsTwap() (gas: 53218)
[PASS] test_Oracle_SpotZero() (gas: 51648)
[PASS] test_Oracle_TwapZeroFailSafe() (gas: 51083)
[PASS] test_SpinCap_AtMaxSpinBoundary() (gas: 58293)
[PASS] test_SpinCap_ExceedsCapped() (gas: 58729)
[PASS] test_WarnBoundary_AtWarnStartsCooling() (gas: 56485)
[PASS] test_WindowRollover_BeforeBoundaryNoOp() (gas: 50967)
[PASS] test_WindowRollover_ExactBoundary() (gas: 53124)
Suite result: ok. 14 passed; 0 failed; 0 skipped; finished in 26.93ms (1.43ms CPU time)

Ran 2 tests for test/ERC4626GuardFuzz.t.sol:ERC4626GuardFuzzTest
[PASS] testFuzz_DepositWithdrawRoundTrip(uint256,uint256) (runs: 256, μ: 222454, ~: 228779)
[PASS] test_ShockBlocksWithdraw() (gas: 342558)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 46.84ms (36.94ms CPU time)

Ran 5 tests for test/SpinGlassGuard.t.sol:SpinGlassGuardTest
[PASS] test_01_NormalDepositWithdraw() (gas: 269593)
Logs:
  gas used (normal withdraw, guard on): 89529

[PASS] test_02_FlashLoanShock_BlocksDrain() (gas: 357953)
[PASS] test_02b_ModerateShock_Throttles() (gas: 329076)
[PASS] test_03_GriefingResistance() (gas: 6173193)
[PASS] test_04_ThermalRelaxation() (gas: 427457)
Logs:
  energy after outflow spike: 499999999999999998
  windowStart: 302
  windowWithdrawn after poke: 0
  block.number now: 302
  energy after window rollover: 0

Suite result: ok. 5 passed; 0 failed; 0 skipped; finished in 47.94ms (6.96ms CPU time)

Ran 6 tests for test/SpinGlassInvariant.t.sol:SpinGlassInvariantTest
[PASS] testFuzz_CoolingMonotoneWithDivergence(uint256) (runs: 256, μ: 182951, ~: 183032)
[PASS] testFuzz_CriticalRevertsNonDust(uint256,uint256) (runs: 256, μ: 125361, ~: 125461)
[PASS] testFuzz_DepositExemptUnderCritical(uint256) (runs: 256, μ: 106918, ~: 106834)
[PASS] testFuzz_DustBypassNeverReverts(uint256,uint256) (runs: 256, μ: 82825, ~: 83378)
[PASS] testFuzz_SpinBoundsAndCooling(uint256,uint256,uint256) (runs: 256, μ: 81715, ~: 81768)
[PASS] test_WindowRolloverResets() (gas: 174322)
Suite result: ok. 6 passed; 0 failed; 0 skipped; finished in 35.81ms (135.27ms CPU time)

Ran 2 tests for test/Lo0pForkGuard.t.sol:Lo0pForkGuardTest
[PASS] test_01_NoGuard_BorrowDrains() (gas: 845886)
Logs:
  pre-pump sqrtPriceX96: 11210871941394858209316230892112
  pre-pump price WAD: 20022560567693615388867
  LOOP bought: 672000
  post-pump sqrtPriceX96: 4428373028129899921086570558994
  spot price WAD after pump: 3124130929042579563004
  ETH borrowed (no guard): 62
  ETH delta: 60

[PASS] test_02_GuardBlocksBorrow() (gas: 585858)
Logs:
  pre-pump sqrtPriceX96: 11210871941394858209316230892112
  pre-pump price WAD: 20022560567693615388867
  twap WAD (pre-pump): 20022560567693615388867
  spot WAD (post-pump): 3124130929042579563004
  s1 raw WAD (price divergence): 843969460425388240
  s2 raw WAD (outflow velocity): 10000000000000000000
  energy raw WAD: 127128750380012146112
  cooling raw WAD: 0

Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 898.85ms (2.26ms CPU time)

Ran 2 tests for test/Exploit2MoonwellForkGuard.t.sol:MoonwellForkGuardTest
[PASS] test_01_Moonwell_UnguardedLiquidationDrains() (gas: 2900632)
Logs:
  cbETH moved into pool2: 242
  ETH profit to owner: 272296491416394937157

[PASS] test_02_GuardBlocksMoonwellOutflow() (gas: 226478)
Logs:
  oracle spot WAD: 311214868784521261
  oracle twap WAD: 311214868784521261
  s1 raw WAD: 0
  s2 raw WAD: 10000000000000000000
  energy raw WAD: 105000000000000000000
  cooling raw WAD: 0

Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 1.43s (5.13ms CPU time)

Ran 10 test suites in 1.43s (2.53s CPU time): 43 tests passed, 0 failed, 0 skipped (43 total tests)
```
