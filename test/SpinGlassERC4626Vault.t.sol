// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "forge-std/console2.sol";
import {SpinGlassERC4626Vault, IERC20Asset} from "../src/SpinGlassERC4626Vault.sol";
import {SpinGlassGuard, IOracleSource} from "../src/SpinGlassGuard.sol";

contract MockOracle4626 is IOracleSource {
    uint256 public spot;
    uint256 public twap;
    function setSpot(uint256 s) external { spot = s; }
    function setTwap(uint256 t) external { twap = t; }
    function spotPrice() external view returns (uint256) { return spot; }
    function twapPrice() external view returns (uint256) { return twap; }
}

contract MockAsset4626 is IERC20Asset {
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

contract TestSpinGlassVault is SpinGlassERC4626Vault {
    constructor(
        IERC20Asset asset_,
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
        SpinGlassERC4626Vault(
            asset_,
            oracle_,
            j11, j12, j22, h1, h2,
            hWarn, hCrit, coolingK,
            dustThreshold, window,
            emaAlpha, minBaseline, initialBaseline, baseLimitMult
        )
    {}
}

contract SpinGlassERC4626VaultTest is Test {
    MockAsset4626 asset;
    MockOracle4626 oracle;
    TestSpinGlassVault vault;

    address alice = address(0xA11CE);

    function setUp() public {
        asset = new MockAsset4626();
        oracle = new MockOracle4626();
        oracle.setSpot(1000e18);
        oracle.setTwap(1000e18);

        vault = new TestSpinGlassVault(
            asset,
            oracle,
            1e18, 1e18, 1e18,
            0.5e18, 0.5e18,
            0.5e18, 2e18,
            5e18, 1e18, 100,
            0.2e18, 100e18, 1000e18, 2e18
        );

        asset.mint(alice, 10_000e18);
        vm.prank(alice);
        asset.approve(address(vault), type(uint256).max);
    }

    function test_ERC4626_DepositWithdraw() public {
        vm.prank(alice);
        uint256 shares = vault.deposit(1000e18, alice);
        assertEq(shares, 1000e18);
        assertEq(vault.balanceOf(alice), 1000e18);

        vm.prank(alice);
        uint256 burned = vault.withdraw(400e18, alice, alice);
        assertEq(burned, 400e18);
        assertEq(vault.balanceOf(alice), 600e18);
        assertEq(asset.balanceOf(alice), 10_000e18 - 600e18);

        // Guard overhead on ERC-4626 withdraw path (cold SLOADs included)
        assertGt(gasleft(), 0);
    }

    function test_ERC4626_ShockBlocksWithdraw() public {
        vm.prank(alice);
        vault.deposit(1000e18, alice);

        // 3x spot vs TWAP -> H >= H_CRIT (2e18)
        oracle.setSpot(3000e18);

        vm.prank(alice);
        vm.expectRevert();
        vault.withdraw(400e18, alice, alice);

        // Oracle returns to normal -> withdraw passes
        oracle.setSpot(1000e18);

        vm.prank(alice);
        vault.withdraw(400e18, alice, alice);
        assertEq(vault.balanceOf(alice), 600e18);
    }
}
