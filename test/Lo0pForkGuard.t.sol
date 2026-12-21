// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import "forge-std/Test.sol";
import "forge-std/console2.sol";
import {FixedPointMathLib} from "solady/utils/FixedPointMathLib.sol";
import {SpinGlassGuard, IOracleSource} from "../src/SpinGlassGuard.sol";

struct PoolKey {
    address currency0;
    address currency1;
    uint24 fee;
    int24 tickSpacing;
    address hooks;
}

struct SwapParams {
    bool zeroForOne;
    int256 amountSpecified;
    uint160 sqrtPriceLimitX96;
}

interface IUniswapV4PoolManager {
    function unlock(bytes calldata data) external returns (bytes memory);
    function swap(PoolKey memory key, SwapParams memory params, bytes calldata hookData) external returns (int256);
    function settle() external payable returns (uint256);
    function sync(address currency) external;
    function take(address currency, address to, uint256 amount) external;
    function extsload(bytes32 slot) external view returns (bytes32);
}

interface ILendingHook {
    function borrow(uint256 collateralLOOP) external returns (uint256 boundBand, uint256 debtETH);
}

interface IERC20Min {
    function balanceOf(address) external view returns (uint256);
    function approve(address, uint256) external returns (bool);
    function transfer(address, uint256) external returns (bool);
}

/// @notice Fork-backed oracle: reads live v4 slot0 via extsload; TWAP is pinned pre-pump.
contract ForkOracle is IOracleSource {
    IUniswapV4PoolManager public constant MANAGER = IUniswapV4PoolManager(0x000000000004444c5dc75cB358380D2e3dE08A90);
    bytes32 public slot0Slot;
    uint256 public twapWad;

    constructor(bytes32 _slot0Slot, uint160 initialSqrtPriceX96) {
        slot0Slot = _slot0Slot;
        twapWad = _sqrtToPrice(initialSqrtPriceX96);
    }

    function spotPrice() external view returns (uint256) {
        bytes32 data = MANAGER.extsload(slot0Slot);
        uint160 sqrtP = uint160(uint256(data));
        return _sqrtToPrice(sqrtP);
    }

    function twapPrice() external view returns (uint256) {
        return twapWad;
    }

    /// @dev Converts sqrtPriceX96 to price * 1e18 (WAD).
    function _sqrtToPrice(uint160 sqrtPriceX96) internal pure returns (uint256) {
        uint256 raw = FixedPointMathLib.mulDiv(uint256(sqrtPriceX96), uint256(sqrtPriceX96), 1 << 96);
        return FixedPointMathLib.divWad(raw, 1 << 96);
    }
}

/// @notice Harness exposing _beforeWithdraw for the benchmark.
contract GuardHarness is SpinGlassGuard {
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

    function checkOutflow(uint256 amount) external {
        _beforeWithdraw(amount);
    }
}

contract Lo0pForkGuardTest is Test {
    IUniswapV4PoolManager constant MANAGER = IUniswapV4PoolManager(0x000000000004444c5dc75cB358380D2e3dE08A90);
    address constant LOOP = 0x00000000000050806673B532D7486ac114c1De3F;
    address constant HOOK = 0xB0cc755B03aBf0b981Dd57A0FB12b8a54E08facc;

    uint256 constant FORK_BLOCK = 26_637_448;
    int24 constant TICK_SPACING = 60;
    uint160 constant MIN_SQRT_PRICE_PLUS_1 = 4_295_128_740;

    PoolKey poolKey;
    bytes32 poolId;
    bytes32 slot0Slot;

    ForkOracle oracle;
    GuardHarness guard;
    uint160 prePumpSqrtPrice;

    function setUp() public {
        vm.createSelectFork(vm.envString("MAINNET_RPC_URL"), FORK_BLOCK);

        poolKey = PoolKey({
            currency0: address(0),
            currency1: LOOP,
            fee: 0,
            tickSpacing: TICK_SPACING,
            hooks: HOOK
        });
        poolId = keccak256(abi.encode(poolKey));

        // v4 PoolManager stores _pools at slot 6; Pool.State.slot0 is offset 0.
        slot0Slot = keccak256(abi.encodePacked(poolId, bytes32(uint256(6))));
        bytes32 slot0Data = MANAGER.extsload(slot0Slot);
        prePumpSqrtPrice = uint160(uint256(slot0Data));
        console2.log("pre-pump sqrtPriceX96:", uint256(prePumpSqrtPrice));

        oracle = new ForkOracle(slot0Slot, prePumpSqrtPrice);
        console2.log("pre-pump price WAD:", oracle.twapPrice());

        guard = new GuardHarness(
            IOracleSource(address(oracle)),
            5e18, 1e18, 1e18,       // J11, J12, J22
            2e18, 0.5e18,           // H1, H2
            0.5e18, 2e18,           // H_WARN, H_CRIT
            5e18,                   // COOLING_K
            1e18,                   // DUST_THRESHOLD
            100,                    // WINDOW
            0.2e18,                 // EMA_ALPHA
            100e18,                 // MIN_BASELINE
            1000e18,                // INITIAL_BASELINE
            2e18                    // BASE_LIMIT_MULT
        );

        deal(address(this), 80 ether);
    }

    function unlockCallback(bytes calldata data) external returns (bytes memory) {
        require(msg.sender == address(MANAGER), "only PM");
        uint256 loopOut = abi.decode(data, (uint256));

        int256 packed = MANAGER.swap(
            poolKey,
            SwapParams({
                zeroForOne: true,
                amountSpecified: int256(loopOut),
                sqrtPriceLimitX96: MIN_SQRT_PRICE_PLUS_1
            }),
            ""
        );
        uint256 ethOwed = uint256(uint128(-int128(packed >> 128)));
        MANAGER.sync(address(0));
        MANAGER.settle{value: ethOwed}();
        MANAGER.take(LOOP, address(this), loopOut);
        return "";
    }

    receive() external payable {}

    function _pump() internal {
        MANAGER.unlock(abi.encode(uint256(672_000 ether)));
    }

    // ── Test 1: WITHOUT guard — pump + borrow drains ~60 ETH ──────────────
    function test_01_NoGuard_BorrowDrains() public {
        _pump();
        uint256 loopBal = IERC20Min(LOOP).balanceOf(address(this));
        console2.log("LOOP bought:", loopBal / 1e18);
        assertGt(loopBal, 600_000e18, "bought ~672k LOOP");

        bytes32 slot0After = MANAGER.extsload(slot0Slot);
        uint160 pumpedSqrtPrice = uint160(uint256(slot0After));
        console2.log("post-pump sqrtPriceX96:", uint256(pumpedSqrtPrice));
        console2.log("spot price WAD after pump:", oracle.spotPrice());

        vm.roll(FORK_BLOCK + 4);
        vm.warp(block.timestamp + 48);

        IERC20Min(LOOP).approve(HOOK, 485_000e18);

        uint256 ethBefore = address(this).balance;
        (, uint256 debt) = ILendingHook(HOOK).borrow(485_000e18);
        uint256 ethAfter = address(this).balance;

        console2.log("ETH borrowed (no guard):", debt / 1e18);
        console2.log("ETH delta:", (ethAfter - ethBefore) / 1e18);
        assertGt(debt, 50 ether, "borrow should drain >50 ETH");
    }

    // ── Test 2: WITH guard — same setup, guard blocks the outflow ─────────
    function test_02_GuardBlocksBorrow() public {
        _pump();
        uint256 loopBal = IERC20Min(LOOP).balanceOf(address(this));
        assertGt(loopBal, 600_000e18);

        vm.roll(FORK_BLOCK + 4);

        (uint256 energy, uint256 s1, uint256 s2, uint256 cooling) = guard.currentEnergy();
        console2.log("energy after pump:", energy / 1e18);
        console2.log("s1 (price divergence, WAD):", s1 / 1e18);
        console2.log("s2 (outflow velocity, WAD):", s2 / 1e18);
        console2.log("cooling factor (WAD):", cooling);

        vm.expectRevert();
        guard.checkOutflow(60 ether);
    }
}
