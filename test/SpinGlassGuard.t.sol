// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "forge-std/console2.sol";
import {MockVaultWithGuard, IERC20} from "../src/MockVaultWithGuard.sol";
import {SpinGlassGuard, IOracleSource} from "../src/SpinGlassGuard.sol";

contract MockOracle is IOracleSource {
    uint256 public spot;
    uint256 public twap;
    function setSpot(uint256 s) external { spot = s; }
    function setTwap(uint256 t) external { twap = t; }
    function spotPrice() external view returns (uint256) { return spot; }
    function twapPrice() external view returns (uint256) { return twap; }
}

contract MockERC20 is IERC20 {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    function mint(address to, uint256 amount) external { balanceOf[to] += amount; }
    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }
    function transfer(address to, uint256 amount) external returns (bool) {
        balanceOf[msg.sender] -= amount;
        balanceOf[to] += amount;
        return true;
    }
    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        allowance[from][msg.sender] -= amount;
        balanceOf[from] -= amount;
        balanceOf[to] += amount;
        return true;
    }
}

contract SpinGlassGuardTest is Test {
    MockERC20 token;
    MockOracle oracle;
    MockVaultWithGuard vault;

    address alice = address(0xA11CE);
    address attacker = address(0xBAD);

    function setUp() public {
        token = new MockERC20();
        oracle = new MockOracle();
        oracle.setSpot(1000e18);
        oracle.setTwap(1000e18);

        vault = new MockVaultWithGuard(
            token, oracle,
            1e18, 1e18, 1e18,
            0.5e18, 0.5e18,
            0.5e18, 2e18,
            5e18, 1e18, 100,
            0.2e18, 100e18, 1000e18, 2e18
        );

        token.mint(alice, 10_000e18);
        token.mint(attacker, 10_000e18);

        vm.prank(alice);
        token.approve(address(vault), type(uint256).max);
        vm.prank(attacker);
        token.approve(address(vault), type(uint256).max);
    }

    function test_01_NormalDepositWithdraw() public {
        vm.prank(alice);
        vault.deposit(1000e18);

        vm.prank(alice);
        uint256 g0 = gasleft();
        vault.withdraw(500e18);
        uint256 used = g0 - gasleft();

        console2.log("gas used (normal withdraw, guard on):", used);
        assertEq(token.balanceOf(alice), 10_000e18 - 500e18);
        assertEq(vault.shares(alice), 500e18);
    }

    function test_02_FlashLoanShock_BlocksDrain() public {
        vm.prank(alice);
        vault.deposit(1000e18);

        oracle.setSpot(3000e18);

        // Expect exactly SpinGlass_Crystallized(5e18, 2e18) — full revert data
        bytes memory expected = abi.encodeWithSelector(
            SpinGlassGuard.SpinGlass_Crystallized.selector,
            uint256(5e18),
            uint256(2e18)
        );

        vm.prank(alice);
        vm.expectRevert(expected);
        vault.withdraw(900e18);

        // Oracle heals → same withdraw succeeds
        oracle.setSpot(1000e18);
        vm.prank(alice);
        vault.withdraw(900e18);

        assertEq(token.balanceOf(alice), 10_000e18 - 100e18);
    }

    function test_02b_ModerateShock_Throttles() public {
        vm.prank(alice);
        vault.deposit(1000e18);

        oracle.setSpot(2000e18);

        // Small withdrawal under throttle limit → passes
        vm.prank(alice);
        vault.withdraw(10e18);

        // Large withdrawal → reverts (any revert is fine; exact limit is computed via expWad)
        vm.prank(alice);
        vm.expectRevert();
        vault.withdraw(100e18);
    }

    function test_03_GriefingResistance() public {
        vm.prank(alice);
        vault.deposit(1000e18);

        vm.startPrank(attacker);
        vault.deposit(1000e18);
        for (uint256 i = 0; i < 100; i++) {
            vault.withdraw(0.5e18);
        }
        vm.stopPrank();

        vm.prank(alice);
        vault.withdraw(500e18);

        assertEq(vault.shares(alice), 500e18);
    }

    function test_04_ThermalRelaxation() public {
        vm.prank(alice);
        vault.deposit(2000e18);

        vm.roll(block.number + 101);
        vm.prank(alice);
        vault.deposit(1);

        vm.prank(alice);
        vault.withdraw(1200e18);

        (uint256 energyBefore, , , ) = vault.currentEnergy();
        console2.log("energy after outflow spike:", energyBefore);
        assertGt(energyBefore, 0);

        // Roll well past the window and trigger rollover
        vm.roll(block.number + 200);
        vault.poke();

        (uint256 ws, uint256 ww, ) = vault.windowState();
        console2.log("windowStart:", ws);
        console2.log("windowWithdrawn after poke:", ww);
        console2.log("block.number now:", block.number);

        (uint256 energyAfter, , , ) = vault.currentEnergy();
        console2.log("energy after window rollover:", energyAfter);
        assertEq(ww, 0, "window should be reset");
        assertLt(energyAfter, energyBefore);
    }
}
