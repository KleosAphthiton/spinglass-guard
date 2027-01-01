# SpinGlassGuard v0.2 benchmark report

- Generated (UTC): 2027-01-01T10:06:20Z
- Git commit: 3524ecf
- Command: forge test -vv

## Key benchmark lines

```text
Ran 2 tests for test/SpinGlassERC4626Vault.t.sol:SpinGlassERC4626VaultTest
[PASS] test_ERC4626_DepositWithdraw() (gas: 253157)
[PASS] test_ERC4626_ShockBlocksWithdraw() (gas: 345469)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 2.16ms (692.78µs CPU time)
Ran 3 tests for test/AdapterCallbackMocks.t.sol:AdapterCallbackMocksTest
[PASS] test_EVKHookTargetCheck_NormalAndCritical() (gas: 136242)
[PASS] test_V4HookCallback_CriticalRevertsNonDust() (gas: 86658)
[PASS] test_V4HookCallback_NormalAndInflow() (gas: 103747)
Suite result: ok. 3 passed; 0 failed; 0 skipped; finished in 7.03ms (1.11ms CPU time)
Ran 2 tests for test/ERC4626GuardFuzz.t.sol:ERC4626GuardFuzzTest
[PASS] testFuzz_DepositWithdrawRoundTrip(uint256,uint256) (runs: 256, μ: 222273, ~: 228756)
[PASS] test_ShockBlocksWithdraw() (gas: 342539)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 34.54ms (33.54ms CPU time)
Ran 5 tests for test/SpinGlassGuard.t.sol:SpinGlassGuardTest
[PASS] test_01_NormalDepositWithdraw() (gas: 269593)
  gas used (normal withdraw, guard on): 89529
[PASS] test_02_FlashLoanShock_BlocksDrain() (gas: 357953)
[PASS] test_02b_ModerateShock_Throttles() (gas: 329076)
[PASS] test_03_GriefingResistance() (gas: 6173193)
[PASS] test_04_ThermalRelaxation() (gas: 427457)
Suite result: ok. 5 passed; 0 failed; 0 skipped; finished in 34.56ms (6.09ms CPU time)
Ran 6 tests for test/SpinGlassInvariant.t.sol:SpinGlassInvariantTest
[PASS] testFuzz_CoolingMonotoneWithDivergence(uint256) (runs: 256, μ: 182936, ~: 183032)
[PASS] testFuzz_CriticalRevertsNonDust(uint256,uint256) (runs: 256, μ: 125351, ~: 125461)
[PASS] testFuzz_DepositExemptUnderCritical(uint256) (runs: 256, μ: 106924, ~: 106834)
[PASS] testFuzz_DustBypassNeverReverts(uint256,uint256) (runs: 256, μ: 82934, ~: 83390)
[PASS] testFuzz_SpinBoundsAndCooling(uint256,uint256,uint256) (runs: 256, μ: 81637, ~: 81741)
[PASS] test_WindowRolloverResets() (gas: 174322)
Suite result: ok. 6 passed; 0 failed; 0 skipped; finished in 34.63ms (123.17ms CPU time)
Ran 2 tests for test/Lo0pForkGuard.t.sol:Lo0pForkGuardTest
[PASS] test_01_NoGuard_BorrowDrains() (gas: 845886)
  ETH borrowed (no guard): 62
[PASS] test_02_GuardBlocksBorrow() (gas: 585858)
  s1 raw WAD (price divergence): 843969460425388240
  s2 raw WAD (outflow velocity): 10000000000000000000
  energy raw WAD: 127128750380012146112
  cooling raw WAD: 0
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 787.07ms (3.09ms CPU time)
Ran 6 test suites in 787.85ms (899.99ms CPU time): 20 tests passed, 0 failed, 0 skipped (20 total tests)
```

## Full sanitized output

```text
No files changed, compilation skipped

Ran 2 tests for test/SpinGlassERC4626Vault.t.sol:SpinGlassERC4626VaultTest
[PASS] test_ERC4626_DepositWithdraw() (gas: 253157)
[PASS] test_ERC4626_ShockBlocksWithdraw() (gas: 345469)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 2.16ms (692.78µs CPU time)

Ran 3 tests for test/AdapterCallbackMocks.t.sol:AdapterCallbackMocksTest
[PASS] test_EVKHookTargetCheck_NormalAndCritical() (gas: 136242)
[PASS] test_V4HookCallback_CriticalRevertsNonDust() (gas: 86658)
[PASS] test_V4HookCallback_NormalAndInflow() (gas: 103747)
Suite result: ok. 3 passed; 0 failed; 0 skipped; finished in 7.03ms (1.11ms CPU time)

Ran 2 tests for test/ERC4626GuardFuzz.t.sol:ERC4626GuardFuzzTest
[PASS] testFuzz_DepositWithdrawRoundTrip(uint256,uint256) (runs: 256, μ: 222273, ~: 228756)
[PASS] test_ShockBlocksWithdraw() (gas: 342539)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 34.54ms (33.54ms CPU time)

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

Suite result: ok. 5 passed; 0 failed; 0 skipped; finished in 34.56ms (6.09ms CPU time)

Ran 6 tests for test/SpinGlassInvariant.t.sol:SpinGlassInvariantTest
[PASS] testFuzz_CoolingMonotoneWithDivergence(uint256) (runs: 256, μ: 182936, ~: 183032)
[PASS] testFuzz_CriticalRevertsNonDust(uint256,uint256) (runs: 256, μ: 125351, ~: 125461)
[PASS] testFuzz_DepositExemptUnderCritical(uint256) (runs: 256, μ: 106924, ~: 106834)
[PASS] testFuzz_DustBypassNeverReverts(uint256,uint256) (runs: 256, μ: 82934, ~: 83390)
[PASS] testFuzz_SpinBoundsAndCooling(uint256,uint256,uint256) (runs: 256, μ: 81637, ~: 81741)
[PASS] test_WindowRolloverResets() (gas: 174322)
Suite result: ok. 6 passed; 0 failed; 0 skipped; finished in 34.63ms (123.17ms CPU time)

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

Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 787.07ms (3.09ms CPU time)

Ran 6 test suites in 787.85ms (899.99ms CPU time): 20 tests passed, 0 failed, 0 skipped (20 total tests)
```
