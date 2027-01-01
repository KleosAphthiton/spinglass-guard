// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import {SpinGlassERC4626Vault, IERC20Asset} from "../src/SpinGlassERC4626Vault.sol";
import {IOracleSource} from "../src/SpinGlassGuard.sol";

contract MockOracleVaultInv is IOracleSource {
    uint256 public spot = 1000e18;
    uint256 public twap = 1000e18;

    function setSpot(uint256 s) external { spot = s; }
    function setTwap(uint256 t) external { twap = t; }
    function spotPrice() external view returns (uint256) { return spot; }
    function twapPrice() external view returns (uint256) { return twap; }
}

contract MockAssetVaultInv is IERC20Asset {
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

contract TestVaultInv is SpinGlassERC4626Vault {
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
            j11, j12, j22,
            h1, h2,
            hWarn, hCrit, coolingK,
            dustThreshold, window,
            emaAlpha, minBaseline, initialBaseline, baseLimitMult
        )
    {}
}

contract ERC4626GuardFuzzTest is Test {
    MockOracleVaultInv oracle;
    MockAssetVaultInv asset;
    TestVaultInv vault;

    function setUp() public {
        oracle = new MockOracleVaultInv();
        asset = new MockAssetVaultInv();
        vault = new TestVaultInv(
            asset,
            oracle,
            1e18, 1e18, 1e18,
            0.5e18, 0.5e18,
            0.5e18, 2e18,
            5e18, 1e18, 100,
            0.2e18, 100e18, 1000e18, 2e18
        );
        asset.mint(address(this), 1e30);
        asset.approve(address(vault), type(uint256).max);
    }

    function testFuzz_DepositWithdrawRoundTrip(uint256 amountRaw, uint256 wRaw) public {
        uint256 amount = bound(amountRaw, 1e18, 1000e18);
        uint256 w = bound(wRaw, 1, amount);

        uint256 shares = vault.deposit(amount, address(this));
        assertEq(shares, amount);

        uint256 burned = vault.withdraw(w, address(this), address(this));
        assertEq(burned, w);
        assertEq(vault.balanceOf(address(this)), amount - w);
    }

    function test_ShockBlocksWithdraw() public {
        vault.deposit(1000e18, address(this));
        oracle.setSpot(3000e18);

        vm.expectRevert();
        vault.withdraw(400e18, address(this), address(this));

        oracle.setSpot(1000e18);
        vault.withdraw(400e18, address(this), address(this));
        assertEq(vault.balanceOf(address(this)), 600e18);
    }
}
