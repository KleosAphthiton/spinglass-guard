// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import {SpinGlassActionGuard} from "../src/adapters/SpinGlassActionGuard.sol";
import {IOracleSource} from "../src/SpinGlassGuard.sol";

contract MockOracleAdapter is IOracleSource {
    uint256 public spot;
    uint256 public twap;
    function set(uint256 s, uint256 t) external { spot = s; twap = t; }
    function spotPrice() external view returns (uint256) { return spot; }
    function twapPrice() external view returns (uint256) { return twap; }
}

/// @notice Minimal v4-style hook callback simulation: outflow check runs before
///         pool reserve/liquidity action; inflow after.
contract MockV4HookCallbacks {
    SpinGlassActionGuard public immutable guard;

    constructor(SpinGlassActionGuard guard_) {
        guard = guard_;
    }

    function beforeSwapOutflow(uint256 amount) external {
        guard.beforeOutflow(amount);
    }

    function afterSwapInflow(uint256 amount) external {
        guard.afterInflow(amount);
    }
}

/// @notice Minimal Euler EVK HookTarget-style check simulation.
contract MockEVKHookTargetCheck {
    SpinGlassActionGuard public immutable guard;

    constructor(SpinGlassActionGuard guard_) {
        guard = guard_;
    }

    function checkHook(uint256 outflowAmount) external {
        guard.beforeOutflow(outflowAmount);
    }
}

contract AdapterCallbackMocksTest is Test {
    MockOracleAdapter oracle;
    SpinGlassActionGuard guard;
    MockV4HookCallbacks v4Hook;
    MockEVKHookTargetCheck evkCheck;

    uint256 constant WAD = 1e18;

    function setUp() public {
        oracle = new MockOracleAdapter();
        oracle.set(1000e18, 1000e18);

        guard = new SpinGlassActionGuard(
            IOracleSource(address(oracle)),
            5e18, 1e18, 1e18,
            2e18, 0.5e18,
            0.5e18, 2e18,
            5e18, 1e18, 100,
            0.2e18, 1e18, 5e18, 2e18
        );

        v4Hook = new MockV4HookCallbacks(guard);
        evkCheck = new MockEVKHookTargetCheck(guard);
    }

    function test_V4HookCallback_NormalAndInflow() public {
        v4Hook.beforeSwapOutflow(1e18);
        v4Hook.afterSwapInflow(2e18);
    }

    function test_V4HookCallback_CriticalRevertsNonDust() public {
        oracle.set(3000e18, 1000e18); // s1 = 2.0 => H >= H_CRIT
        vm.expectRevert();
        v4Hook.beforeSwapOutflow(60e18);
    }

    function test_EVKHookTargetCheck_NormalAndCritical() public {
        evkCheck.checkHook(1e18);

        oracle.set(3000e18, 1000e18);
        vm.expectRevert();
        evkCheck.checkHook(60e18);
    }
}
