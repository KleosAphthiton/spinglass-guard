// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import {SpinGlassActionGuard} from "../src/adapters/SpinGlassActionGuard.sol";
import {SpinGlassERC4626Vault, IERC20Asset} from "../src/SpinGlassERC4626Vault.sol";
import {IOracleSource} from "../src/SpinGlassGuard.sol";

contract OracleRe is IOracleSource {
    uint256 public spot = 1000e18;
    uint256 public twap = 1000e18;
    function set(uint256 s, uint256 t) external { spot = s; twap = t; }
    function spotPrice() external view returns (uint256) { return spot; }
    function twapPrice() external view returns (uint256) { return twap; }
}

/// @notice Malicious ERC20 that re-enters vault.deposit on transferFrom.
contract ReentrantToken is IERC20Asset {
    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;

    SpinGlassERC4626Vault public target;
    bool public armed;

    function arm(SpinGlassERC4626Vault t) external { target = t; armed = true; }
    function mint(address to, uint256 a) external { balanceOf[to] += a; }

    function approve(address sp, uint256 a) external returns (bool) {
        allowance[msg.sender][sp] = a; return true;
    }

    function transfer(address to, uint256 a) external returns (bool) {
        balanceOf[msg.sender] -= a; balanceOf[to] += a; return true;
    }

    function transferFrom(address f, address to, uint256 a) external returns (bool) {
        allowance[f][msg.sender] -= a;
        balanceOf[f] -= a;
        balanceOf[to] += a;
        if (armed) {
            armed = false;
            // try reentrant deposit: should not corrupt accounting
            try target.deposit(1e18, address(this)) {} catch {}
        }
        return true;
    }
}

contract VaultRe is SpinGlassERC4626Vault {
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

contract ReentrancyAndNoAdminTest is Test {
    ReentrantToken token;
    OracleRe oracle;
    VaultRe vault;

    function setUp() public {
        token = new ReentrantToken();
        oracle = new OracleRe();
        vault = new VaultRe(token, oracle);
        token.mint(address(this), 1e30);
        token.approve(address(vault), type(uint256).max);
    }

    function test_ReentrantDepositNoAccountingCorruption() public {
        token.arm(vault);
        vault.deposit(100e18, address(this));
        // state must be consistent: supply == balance of depositor
        assertEq(vault.totalSupply(), vault.balanceOf(address(this)));
        assertEq(vault.totalAssets(), token.balanceOf(address(vault)));
    }

    // ---- no-admin / no-backdoor selector checks ----
    function _hasFn(address target, bytes memory data) internal view returns (bool) {
        (bool ok,) = target.staticcall(data);
        return ok;
    }

    function test_NoOwnerBackdoor() public {
        SpinGlassActionGuard g = new SpinGlassActionGuard(
            IOracleSource(address(oracle)),
            1e18, 1e18, 1e18,
            0.5e18, 0.5e18,
            0.5e18, 2e18,
            5e18, 1e18, 100,
            0.2e18, 100e18, 1000e18, 2e18
        );
        assertFalse(_hasFn(address(g), abi.encodeWithSignature("owner()")), "no owner()");
        assertFalse(_hasFn(address(g), abi.encodeWithSignature("transferOwnership(address)", address(this))), "no transferOwnership");
        assertFalse(_hasFn(address(g), abi.encodeWithSignature("pause()")), "no pause()");
        assertFalse(_hasFn(address(g), abi.encodeWithSignature("unpause()")), "no unpause()");
        assertFalse(_hasFn(address(g), abi.encodeWithSignature("upgradeTo(address)", address(this))), "no upgradeTo");
    }

    function test_NoSettersOnGuard() public {
        SpinGlassActionGuard g = new SpinGlassActionGuard(
            IOracleSource(address(oracle)),
            1e18, 1e18, 1e18,
            0.5e18, 0.5e18,
            0.5e18, 2e18,
            5e18, 1e18, 100,
            0.2e18, 100e18, 1000e18, 2e18
        );
        assertFalse(_hasFn(address(g), abi.encodeWithSignature("setThresholds(uint256,uint256)", 1, 2)), "no setThresholds");
        assertFalse(_hasFn(address(g), abi.encodeWithSignature("setBaseline(uint256)", 1)), "no setBaseline");
        assertFalse(_hasFn(address(g), abi.encodeWithSignature("setWindow(uint256)", 1)), "no setWindow");
    }
}
