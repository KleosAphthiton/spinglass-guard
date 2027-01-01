# SpinGlassGuard v0.2 benchmark report

- Generated (UTC): 2027-01-01T09:53:37Z
- Git commit: 68e342e
- Command: forge test -vv

## Key benchmark lines

```text
Ran 2 tests for test/SpinGlassERC4626Vault.t.sol:SpinGlassERC4626VaultTest
[PASS] test_ERC4626_DepositWithdraw() (gas: 253157)
[PASS] test_ERC4626_ShockBlocksWithdraw() (gas: 345469)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 1.99ms (720.79µs CPU time)
Ran 2 tests for test/ERC4626GuardFuzz.t.sol:ERC4626GuardFuzzTest
[PASS] testFuzz_DepositWithdrawRoundTrip(uint256,uint256) (runs: 256, μ: 222294, ~: 228768)
[PASS] test_ShockBlocksWithdraw() (gas: 342539)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 39.58ms (38.87ms CPU time)
Ran 5 tests for test/SpinGlassGuard.t.sol:SpinGlassGuardTest
[PASS] test_01_NormalDepositWithdraw() (gas: 269593)
  gas used (normal withdraw, guard on): 89529
[PASS] test_02_FlashLoanShock_BlocksDrain() (gas: 357953)
[PASS] test_02b_ModerateShock_Throttles() (gas: 329076)
[PASS] test_03_GriefingResistance() (gas: 6173193)
[PASS] test_04_ThermalRelaxation() (gas: 427457)
Suite result: ok. 5 passed; 0 failed; 0 skipped; finished in 39.61ms (6.31ms CPU time)
Ran 6 tests for test/SpinGlassInvariant.t.sol:SpinGlassInvariantTest
[PASS] testFuzz_CoolingMonotoneWithDivergence(uint256) (runs: 256, μ: 182858, ~: 183032)
[PASS] testFuzz_CriticalRevertsNonDust(uint256,uint256) (runs: 256, μ: 125366, ~: 125469)
[PASS] testFuzz_DepositExemptUnderCritical(uint256) (runs: 256, μ: 106950, ~: 107014)
[PASS] testFuzz_DustBypassNeverReverts(uint256,uint256) (runs: 256, μ: 83062, ~: 83390)
[PASS] testFuzz_SpinBoundsAndCooling(uint256,uint256,uint256) (runs: 256, μ: 81636, ~: 81761)
[PASS] test_WindowRolloverResets() (gas: 174322)
Suite result: ok. 6 passed; 0 failed; 0 skipped; finished in 39.61ms (151.00ms CPU time)
Ran 2 tests for test/Lo0pForkGuard.t.sol:Lo0pForkGuardTest
[PASS] test_01_NoGuard_BorrowDrains() (gas: 845886)
  ETH borrowed (no guard): 62
[PASS] test_02_GuardBlocksBorrow() (gas: 585858)
  s1 raw WAD (price divergence): 843969460425388240
  s2 raw WAD (outflow velocity): 10000000000000000000
  energy raw WAD: 127128750380012146112
  cooling raw WAD: 0
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 672.30ms (2.99ms CPU time)
Ran 5 test suites in 673.07ms (793.10ms CPU time): 17 tests passed, 0 failed, 0 skipped (17 total tests)
```

## Full sanitized output

```text
No files changed, compilation skipped

Ran 2 tests for test/SpinGlassERC4626Vault.t.sol:SpinGlassERC4626VaultTest
[PASS] test_ERC4626_DepositWithdraw() (gas: 253157)
[PASS] test_ERC4626_ShockBlocksWithdraw() (gas: 345469)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 1.99ms (720.79µs CPU time)

Ran 2 tests for test/ERC4626GuardFuzz.t.sol:ERC4626GuardFuzzTest
[PASS] testFuzz_DepositWithdrawRoundTrip(uint256,uint256) (runs: 256, μ: 222294, ~: 228768)
[PASS] test_ShockBlocksWithdraw() (gas: 342539)
Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 39.58ms (38.87ms CPU time)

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

Suite result: ok. 5 passed; 0 failed; 0 skipped; finished in 39.61ms (6.31ms CPU time)

Ran 6 tests for test/SpinGlassInvariant.t.sol:SpinGlassInvariantTest
[PASS] testFuzz_CoolingMonotoneWithDivergence(uint256) (runs: 256, μ: 182858, ~: 183032)
[PASS] testFuzz_CriticalRevertsNonDust(uint256,uint256) (runs: 256, μ: 125366, ~: 125469)
[PASS] testFuzz_DepositExemptUnderCritical(uint256) (runs: 256, μ: 106950, ~: 107014)
[PASS] testFuzz_DustBypassNeverReverts(uint256,uint256) (runs: 256, μ: 83062, ~: 83390)
[PASS] testFuzz_SpinBoundsAndCooling(uint256,uint256,uint256) (runs: 256, μ: 81636, ~: 81761)
[PASS] test_WindowRolloverResets() (gas: 174322)
Suite result: ok. 6 passed; 0 failed; 0 skipped; finished in 39.61ms (151.00ms CPU time)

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

Suite result: ok. 2 passed; 0 failed; 0 skipped; finished in 672.30ms (2.99ms CPU time)

Ran 5 test suites in 673.07ms (793.10ms CPU time): 17 tests passed, 0 failed, 0 skipped (17 total tests)
```
