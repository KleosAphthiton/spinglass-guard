// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import {SpinGlassGuard, IOracleSource} from "../src/SpinGlassGuard.sol";

contract OracleEdge is IOracleSource {
    uint256 public spot;
    uint256 public twap;
    function set(uint256 s, uint256 t) external { spot = s; twap = t; }
    function spotPrice() external view returns (uint256) { return spot; }
    function twapPrice() external view returns (uint256) { return twap; }
}

contract HarnessEdge is SpinGlassGuard {
    constructor(
        IOracleSource oracle_,
        uint256 j11, uint256 j12, uint256 j22,
        uint256 h1, uint256 h2,
        uint256 hWarn, uint256 hCrit, uint256 coolingK,
        uint256 dustThreshold, uint256 window, uint256 emaAlpha,
        uint256 minBaseline, uint256 initialBaseline, uint256 baseLimitMult
    )
        SpinGlassGuard(
            oracle_, j11, j12, j22, h1, h2,
            hWarn, hCrit, coolingK,
            dustThreshold, window, emaAlpha,
            minBaseline, initialBaseline, baseLimitMult
        )
    {}
    function outflow(uint256 amount) external { _beforeWithdraw(amount); }
    function inflow(uint256 amount) external { _afterDeposit(amount); }
    function rollNow() external { _rollWindowIfNeeded(); }
}

contract GuardBoundariesTest is Test {
    OracleEdge oracle;
    HarnessEdge guard;

    uint256 constant WAD = 1e18;
    uint256 constant MAX_SPIN = 10e18;
    uint256 constant H_WARN = 0.5e18;
    uint256 constant H_CRIT = 2e18;
    uint256 constant DUST = 1e18;

    function setUp() public {
        oracle = new OracleEdge();
        oracle.set(1000e18, 1000e18);
        guard = new HarnessEdge(
            IOracleSource(address(oracle)),
            1e18, 1e18, 1e18,
            0.5e18, 0.5e18,
            H_WARN, H_CRIT, 5e18,
            DUST, 100, 0.2e18,
            100e18, 1000e18, 2e18
        );
    }

    // ---- dust boundary ----
    function test_DustBoundary_ExactBypass() public {
        oracle.set(3000e18, 1000e18); // critical stress
        guard.outflow(DUST);            // == DUST: bypass, no revert
    }

    function test_DustBoundary_OneAboveReverts() public {
        oracle.set(3000e18, 1000e18);
        vm.expectRevert();
        guard.outflow(DUST + 1);        // > DUST: critical -> revert
    }

    // ---- H_CRIT boundary ----
    function test_CritBoundary_ExactHcritReverts() public {
        // spot=3000, twap=1000 -> s1=2e18, s2=0
        // H = J11*s1^2 + H1*s1 = 1*4 + 0.5*2 = 5e18 (>= H_CRIT=2e18)
        oracle.set(3000e18, 1000e18);
        vm.expectRevert();
        guard.outflow(60e18);
    }

    function test_CritBoundary_JustBelowCritStillThrottles() public {
        // s1 such that H just under H_CRIT: pick s1 = 1.3e18
        // spot = 2300, twap = 1000 => s1 = 1.3e18
        // H = 1*1.69 + 0.5*1.3 = 2.34e18 >= crit... pick smaller
        // spot = 2000, twap = 1000 => s1 = 1.0 -> H = 1 + 0.5 = 1.5e18 (warn<H<crit)
        oracle.set(2000e18, 1000e18);
        (uint256 e, , , uint256 c) = guard.previewOutflow(10e18);
        assertGt(e, H_WARN);
        assertLt(e, H_CRIT);
        assertGt(c, 0);
        assertLt(c, WAD);
        guard.outflow(10e18); // small passes under throttle
    }

    // ---- H_WARN boundary ----
    function test_WarnBoundary_AtWarnStartsCooling() public {
        // s1 = 0.5e18 -> H = 0.25 + 0.25 = 0.5e18 == H_WARN exactly
        // spot = 1500, twap = 1000 => s1 = 0.5e18
        oracle.set(1500e18, 1000e18);
        (uint256 e, , , uint256 c) = guard.previewOutflow(0);
        assertEq(e, H_WARN, "exact H_WARN");
        // At exactly H_WARN, exp(-k*0)=exp(0)=WAD
        assertEq(c, WAD, "cooling at exact H_WARN == WAD");
    }

    // ---- spin cap boundary ----
    function test_SpinCap_AtMaxSpinBoundary() public {
        // s1 = 10e18 exactly: spot = 11e18, twap = 1e18
        oracle.set(11e18, 1e18);
        (, uint256 s1, , ) = guard.previewOutflow(0);
        assertEq(s1, MAX_SPIN);
    }

    function test_SpinCap_ExceedsCapped() public {
        oracle.set(12e18, 1e18); // s1 raw would be 11e18
        (, uint256 s1, , ) = guard.previewOutflow(0);
        assertEq(s1, MAX_SPIN, "capped at MAX_SPIN");
    }

    // ---- oracle edge cases ----
    function test_Oracle_TwapZeroFailSafe() public {
        oracle.set(1000e18, 0);
        (, uint256 s1, , uint256 c) = guard.previewOutflow(60e18);
        assertEq(s1, MAX_SPIN, "twap==0 => MAX_SPIN");
        assertEq(c, 0, "crystallized");
    }

    function test_Oracle_SpotZero() public {
        oracle.set(0, 1000e18);
        (, uint256 s1, , ) = guard.previewOutflow(0);
        assertEq(s1, 1e18, "100% downside divergence");
    }

    function test_Oracle_SpotBelowTwap() public {
        oracle.set(500e18, 1000e18);
        (, uint256 s1, , ) = guard.previewOutflow(0);
        assertEq(s1, 0.5e18, "abs diff direction");
    }

    function test_Oracle_SpotEqualsTwap() public {
        oracle.set(1000e18, 1000e18);
        (, uint256 s1, , uint256 c) = guard.previewOutflow(0);
        assertEq(s1, 0);
        assertEq(c, WAD);
    }

    function test_Oracle_HugeValuesNoOverflow() public {
        oracle.set(1e30, 1e30);
        (, uint256 s1, , ) = guard.previewOutflow(0);
        assertEq(s1, 0);
    }

    // ---- window rollover edges ----
    function test_WindowRollover_ExactBoundary() public {
        vm.roll(block.number + 100); // windowStart + WINDOW exactly
        guard.rollNow();
        (uint256 ws, uint256 ww, uint256 wd) = guard.windowState();
        assertEq(ww, 0);
        assertEq(wd, 0);
        assertEq(ws, block.number);
    }

    function test_WindowRollover_BeforeBoundaryNoOp() public {
        uint256 ws0;
        (ws0, , ) = guard.windowState();
        vm.roll(ws0 + 99);
        guard.rollNow();
        (uint256 ws1, , ) = guard.windowState();
        assertEq(ws1, ws0, "no rollover before window");
    }
}
