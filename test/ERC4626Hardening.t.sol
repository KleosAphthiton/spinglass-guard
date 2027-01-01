// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import {SpinGlassERC4626Vault, IERC20Asset} from "../src/SpinGlassERC4626Vault.sol";
import {IOracleSource} from "../src/SpinGlassGuard.sol";

contract OracleE4626 is IOracleSource {
    uint256 public spot = 1000e18;
    uint256 public twap = 1000e18;
    function set(uint256 s, uint256 t) external { spot = s; twap = t; }
    function spotPrice() external view returns (uint256) { return spot; }
    function twapPrice() external view returns (uint256) { return twap; }
}

contract AssetE4626 is IERC20Asset {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    function mint(address to, uint256 a) external { balanceOf[to] += a; }
    function approve(address sp, uint256 a) external returns (bool) {
        allowance[msg.sender][sp] = a; return true;
    }
    function transfer(address to, uint256 a) external returns (bool) {
        balanceOf[msg.sender] -= a; balanceOf[to] += a; return true;
    }
    function transferFrom(address f, address to, uint256 a) external returns (bool) {
        allowance[f][msg.sender] -= a; balanceOf[f] -= a; balanceOf[to] += a; return true;
    }
}

contract VaultE4626 is SpinGlassERC4626Vault {
    constructor(IERC20Asset a, IOracleSource o)
        SpinGlassERC4626Vault(
            a, o,
            1e18, 1e18, 1e18,
            0.5e18, 0.5e18,
            0.5e18, 2e18,
            5e18, 1e18, 100,
            0.2e18, 100e18, 1000e18, 2e18
        )
    {}
}

contract ERC4626HardeningTest is Test {
    AssetE4626 asset;
    OracleE4626 oracle;
    VaultE4626 vault;
    address alice = address(0xA11CE);
    address attacker = address(0xBAD);

    function setUp() public {
        asset = new AssetE4626();
        oracle = new OracleE4626();
        vault = new VaultE4626(asset, oracle);

        asset.mint(alice, 1e30);
        asset.mint(attacker, 1e30);
        vm.prank(alice); asset.approve(address(vault), type(uint256).max);
        vm.prank(attacker); asset.approve(address(vault), type(uint256).max);
    }

    function test_DonationAttack_ZeroSharesReverts() public {
        // attacker deposits 1 wei -> 1 share
        vm.prank(attacker);
        vault.deposit(1, attacker);
        assertEq(vault.balanceOf(attacker), 1);
        assertEq(vault.totalSupply(), 1);

        // attacker donates 1000 tokens directly to vault
        vm.prank(attacker);
        asset.transfer(address(vault), 1000e18);

        // alice deposits 100 tokens -> would round to 0 shares
        vm.prank(alice);
        vm.expectRevert(); // now reverts with ERC4626_ZeroShares
        vault.deposit(100e18, alice);
    }

    function test_PreviewWithdraw_RoundsUp() public {
        vm.prank(alice);
        vault.deposit(1000e18, alice);
        // donation of 1e18: supply 1000e18, total 1001e18
        vm.prank(attacker);
        asset.transfer(address(vault), 1e18);

        uint256 shares = vault.previewWithdraw(100e18);
        // 100e18 * 1000e18 / 1001e18 rounded up = 999000999000999001
        assertEq(shares, 99900099900099900100);
    }

    function test_RoundingMultiSmallDeposits() public {
        for (uint256 i = 0; i < 10; i++) {
            vm.prank(alice);
            vault.deposit(10e18, alice);
        }
        assertEq(vault.balanceOf(alice), 100e18);
        assertEq(vault.totalAssets(), 100e18);

        vm.prank(alice);
        vault.withdraw(100e18, alice, alice);
        assertEq(vault.totalAssets(), 0);
        assertEq(vault.totalSupply(), 0);
    }

    function test_RedeemAllSharesReturnsAllAssets() public {
        vm.prank(alice);
        vault.deposit(500e18, alice);
        vm.prank(alice);
        uint256 assets = vault.redeem(500e18, alice, alice);
        assertEq(assets, 500e18);
        assertEq(vault.totalSupply(), 0);
    }
}
