// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import {SpinGlassGuard, IOracleSource} from "../src/SpinGlassGuard.sol";

contract MockOracleInv is IOracleSource {
    uint256 public spot;
    uint256 public twap;

    function setSpot(uint256 s) external { spot = s; }
    function setTwap(uint256 t) external { twap = t; }
    function spotPrice() external view returns (uint256) { return spot; }
    function twapPrice() external view returns (uint256) { return twap; }
}

contract GuardHarnessInv is SpinGlassGuard {
    constructor(
        IOracleSource oracle_,
        uint256 j11,
        uint256 j12,
        uint256 j22,
        uint256 h1,
        uint256 h2,
        uint256 hWarn,
        uint256 hCrit,
        uint256 coolingK,
        uint256 dustThreshold,
        uint256 window,
        uint256 emaAlpha,
        uint256 minBaseline,
        uint256 initialBaseline,
        uint256 baseLimitMult
    )
        SpinGlassGuard(
            oracle_,
            j11, j12, j22, h1, h2,
            hWarn, hCrit, coolingK,
            dustThreshold, window,
            emaAlpha, minBaseline, initialBaseline, baseLimitMult
        )
    {}

    function checkOutflow(uint256 amount) external { _beforeWithdraw(amount); }
    function recordDeposit(uint256 amount) external { _afterDeposit(amount); }
}

contract SpinGlassInvariantTest is Test {
    MockOracleInv oracle;
    GuardHarnessInv guard;

    uint256 constant WAD = 1e18;
    uint256 constant MAX_SPIN = 10e18;
    uint256 constant H_WARN = 0.5e18;
    uint256 constant H_CRIT = 2e18;
    uint256 constant DUST = 1e18;

    function setUp() public {
        oracle = new MockOracleInv();
        oracle.setSpot(1000e18);
        oracle.setTwap(1000e18);
        guard = new GuardHarnessInv(
            IOracleSource(address(oracle)),
            1e18, 1e18, 1e18,
            0.5e18, 0.5e18,
            H_WARN, H_CRIT,
            5e18, DUST, 100,
            0.2e18, 100e18, 1000e18, 2e18
        );
    }

    function _tryOutflow(uint256 amount) internal returns (bool ok) {
        try guard.checkOutflow(amount) {
            return true;
        } catch {
            return false;
        }
    }

    function testFuzz_SpinBoundsAndCooling(uint256 spotRaw, uint256 twapRaw, uint256 amountRaw) public {
        uint256 twap = bound(twapRaw, 1e18, 100_000e18);
        uint256 spot = bound(spotRaw, 0, 1_000_000e18);
        uint256 amount = bound(amountRaw, 0, 50_000e18);
        oracle.setTwap(twap);
        oracle.setSpot(spot);

        (uint256 energy, uint256 s1, uint256 s2, uint256 cooling) = guard.previewOutflow(amount);

        assertLe(s1, MAX_SPIN, "s1 <= MAX_SPIN");
        assertLe(s2, MAX_SPIN, "s2 <= MAX_SPIN");
        assertLe(cooling, WAD, "cooling <= WAD");

        if (energy >= H_CRIT) {
            assertEq(cooling, 0, "crystallized => cooling 0");
        }
        if (energy < H_WARN) {
            assertEq(cooling, WAD, "below warn => cooling 1");
        }
    }

    function testFuzz_DustBypassNeverReverts(uint256 spotRaw, uint256 amountRaw) public {
        uint256 spot = bound(spotRaw, 0, 1_000_000e18);
        uint256 amount = bound(amountRaw, 0, DUST);
        oracle.setSpot(spot);
        assertTrue(_tryOutflow(amount), "dust outflow should not revert");
    }

    function testFuzz_CriticalRevertsNonDust(uint256 twapRaw, uint256 amountRaw) public {
        uint256 twap = bound(twapRaw, 1000e18, 1e21);
        oracle.setTwap(twap);
        oracle.setSpot(twap * 3);
        uint256 amount = bound(amountRaw, DUST + 1, 50_000e18);

        (uint256 energy, uint256 s1, uint256 s2, uint256 cooling) = guard.previewOutflow(amount);
        assertGe(energy, H_CRIT, "critical expected");
        assertEq(cooling, 0, "cooling 0 expected");
        assertFalse(_tryOutflow(amount), "non-dust must revert under critical stress");
        assertLe(s1, MAX_SPIN);
        assertLe(s2, MAX_SPIN);
    }

    function testFuzz_DepositExemptUnderCritical(uint256 amountRaw) public {
        uint256 amount = bound(amountRaw, 1, 10_000e18);
        oracle.setTwap(1000e18);
        oracle.setSpot(3000e18);
        guard.recordDeposit(amount);
    }

    function testFuzz_CoolingMonotoneWithDivergence(uint256 twapRaw) public {
        uint256 twap = bound(twapRaw, 1000e18, 100_000e18);
        oracle.setTwap(twap);

        oracle.setSpot(twap);
        (uint256 e0, uint256 s10, uint256 s20, uint256 c0) = guard.previewOutflow(0);

        oracle.setSpot(twap * 2);
        (uint256 e1, uint256 s11, uint256 s21, uint256 c1) = guard.previewOutflow(0);

        oracle.setSpot(twap * 3);
        (uint256 e2, uint256 s12, uint256 s22, uint256 c2) = guard.previewOutflow(0);

        assertEq(c0, WAD, "baseline cooling 1");
        assertLe(c1, c0, "cooling non-increasing");
        assertEq(c2, 0, "critical cooling 0");
        assertGe(e1, e0);
        assertGe(e2, e1);
        assertLe(s10, MAX_SPIN);
        assertLe(s11, MAX_SPIN);
        assertLe(s12, MAX_SPIN);
        assertLe(s20, MAX_SPIN);
        assertLe(s21, MAX_SPIN);
        assertLe(s22, MAX_SPIN);
    }

    function test_WindowRolloverResets() public {
        guard.recordDeposit(500e18);
        guard.checkOutflow(10e18);
        (uint256 ws0, uint256 ww0, ) = guard.windowState();
        assertEq(ww0, 10e18);
        assertGt(ws0, 0);

        vm.roll(block.number + 101);
        guard.poke();

        (uint256 ws1, uint256 ww1, uint256 wd1) = guard.windowState();
        assertEq(ww1, 0, "windowWithdrawn reset");
        assertEq(wd1, 0, "windowDeposited reset");
        assertEq(ws1, block.number, "windowStart updated");
        assertGe(guard.currentBaseline(), 100e18, "baseline >= min");
    }
}
