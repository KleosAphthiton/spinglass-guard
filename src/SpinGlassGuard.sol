// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {FixedPointMathLib} from "solady/utils/FixedPointMathLib.sol";

interface IOracleSource {
    function spotPrice() external view returns (uint256);
    function twapPrice() external view returns (uint256);
}

abstract contract SpinGlassGuard {
    error SpinGlass_Crystallized(uint256 energy, uint256 crit);
    error SpinGlass_Throttled(uint256 amount, uint256 limit, uint256 cooling);
    error SpinGlass_ZeroAddress();
    error SpinGlass_BadParams();

    event EnergySpike(uint256 indexed energy, uint256 s1, uint256 s2, uint256 coolingFactor);
    event LatticeCooled(uint256 indexed energy, uint256 coolingFactor, uint256 effectiveLimit);
    event ThermalRelaxed(uint256 newBaseline, uint256 windowNetOutflow);

    uint256 internal constant WAD = 1e18;
    uint256 internal constant MAX_SPIN = 10e18;

    uint256 internal immutable J11;
    uint256 internal immutable J12;
    uint256 internal immutable J22;
    uint256 internal immutable H1;
    uint256 internal immutable H2;
    uint256 internal immutable H_WARN;
    uint256 internal immutable H_CRIT;
    uint256 internal immutable COOLING_K;
    uint256 internal immutable DUST_THRESHOLD;
    uint256 internal immutable WINDOW;
    uint256 internal immutable EMA_ALPHA;
    uint256 internal immutable MIN_BASELINE;
    uint256 internal immutable BASE_LIMIT_MULT;

    IOracleSource internal immutable ORACLE;

    uint256 internal windowStart;
    uint256 internal windowWithdrawn;
    uint256 internal windowDeposited;
    uint256 internal baselineOutflow;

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
    ) {
        if (address(oracle_) == address(0)) revert SpinGlass_ZeroAddress();
        if (hCrit <= hWarn) revert SpinGlass_BadParams();
        if (window == 0) revert SpinGlass_BadParams();
        if (emaAlpha > WAD) revert SpinGlass_BadParams();
        if (minBaseline == 0) revert SpinGlass_BadParams();

        ORACLE = oracle_;
        J11 = j11;
        J12 = j12;
        J22 = j22;
        H1 = h1;
        H2 = h2;
        H_WARN = hWarn;
        H_CRIT = hCrit;
        COOLING_K = coolingK;
        DUST_THRESHOLD = dustThreshold;
        WINDOW = window;
        EMA_ALPHA = emaAlpha;
        MIN_BASELINE = minBaseline;
        BASE_LIMIT_MULT = baseLimitMult;

        baselineOutflow = initialBaseline == 0 ? minBaseline : initialBaseline;
        windowStart = block.number;
    }

    function _beforeWithdraw(uint256 amount) internal {
        if (amount <= DUST_THRESHOLD) {
            _rollWindowIfNeeded();
            windowWithdrawn += amount;
            return;
        }

        _rollWindowIfNeeded();

        uint256 projectedWithdrawn = windowWithdrawn + amount;
        uint256 netOutflow = projectedWithdrawn > windowDeposited
            ? projectedWithdrawn - windowDeposited
            : 0;

        (uint256 s1, uint256 s2) = _computeSpins(netOutflow);
        uint256 energy = _computeEnergy(s1, s2);

        if (energy >= H_CRIT) {
            emit EnergySpike(energy, s1, s2, 0);
            revert SpinGlass_Crystallized(energy, H_CRIT);
        }

        uint256 cooling = _coolingFactor(energy);
        uint256 effectiveLimit = _wadMul(_baseOutflowLimit(), cooling);

        if (amount > effectiveLimit) {
            emit EnergySpike(energy, s1, s2, cooling);
            revert SpinGlass_Throttled(amount, effectiveLimit, cooling);
        }

        if (energy >= H_WARN) {
            emit LatticeCooled(energy, cooling, effectiveLimit);
        }

        windowWithdrawn = projectedWithdrawn;
    }

    function _afterDeposit(uint256 amount) internal {
        _rollWindowIfNeeded();
        windowDeposited += amount;
    }

    function poke() external {
        _rollWindowIfNeeded();
    }

    function _computeSpins(uint256 netOutflow) internal view returns (uint256 s1, uint256 s2) {
        uint256 spot = ORACLE.spotPrice();
        uint256 twap = ORACLE.twapPrice();

        if (twap == 0) {
            s1 = MAX_SPIN;
        } else {
            uint256 diff = spot > twap ? spot - twap : twap - spot;
            s1 = _wadDiv(diff, twap);
            if (s1 > MAX_SPIN) s1 = MAX_SPIN;
        }

        uint256 base = baselineOutflow < MIN_BASELINE ? MIN_BASELINE : baselineOutflow;
        if (netOutflow > base) {
            s2 = _wadDiv(netOutflow - base, base);
            if (s2 > MAX_SPIN) s2 = MAX_SPIN;
        } else {
            s2 = 0;
        }
    }

    function _computeEnergy(uint256 s1, uint256 s2) internal view returns (uint256) {
        uint256 t1 = _mulWad3(J11, s1, s1);
        uint256 t2 = 2 * _mulWad3(J12, s1, s2);
        uint256 t3 = _mulWad3(J22, s2, s2);
        uint256 t4 = _wadMul(H1, s1);
        uint256 t5 = _wadMul(H2, s2);
        return t1 + t2 + t3 + t4 + t5;
    }

    function _coolingFactor(uint256 energy) internal view returns (uint256) {
        if (energy < H_WARN) return WAD;
        if (energy >= H_CRIT) return 0;

        uint256 span = H_CRIT - H_WARN;
        uint256 x = _wadDiv(energy - H_WARN, span);
        int256 expArg = -int256(_wadMul(COOLING_K, x));
        return uint256(FixedPointMathLib.expWad(expArg));
    }

    function _baseOutflowLimit() internal view returns (uint256) {
        uint256 base = baselineOutflow < MIN_BASELINE ? MIN_BASELINE : baselineOutflow;
        return _wadMul(base, BASE_LIMIT_MULT);
    }

    function _rollWindowIfNeeded() internal {
        if (block.number >= windowStart + WINDOW) {
            uint256 net = windowWithdrawn > windowDeposited
                ? windowWithdrawn - windowDeposited
                : 0;

            baselineOutflow = _wadMul(EMA_ALPHA, net)
                + _wadMul(WAD - EMA_ALPHA, baselineOutflow);
            if (baselineOutflow < MIN_BASELINE) baselineOutflow = MIN_BASELINE;

            emit ThermalRelaxed(baselineOutflow, net);

            windowStart = block.number;
            windowWithdrawn = 0;
            windowDeposited = 0;
        }
    }

    function _wadMul(uint256 a, uint256 b) private pure returns (uint256) {
        return FixedPointMathLib.mulWad(a, b);
    }

    function _wadDiv(uint256 a, uint256 b) private pure returns (uint256) {
        return FixedPointMathLib.divWad(a, b);
    }

    function _mulWad3(uint256 a, uint256 b, uint256 c) private pure returns (uint256) {
        return _wadMul(_wadMul(a, b), c);
    }

    /// @notice Preview guard state as if `amount` were withdrawn right now.
    function previewOutflow(uint256 amount)
        public
        view
        returns (uint256 energy, uint256 s1, uint256 s2, uint256 cooling)
    {
        uint256 projectedWithdrawn = windowWithdrawn + amount;
        uint256 net = projectedWithdrawn > windowDeposited
            ? projectedWithdrawn - windowDeposited
            : 0;
        (s1, s2) = _computeSpins(net);
        energy = _computeEnergy(s1, s2);
        cooling = _coolingFactor(energy);
    }

    function currentEnergy()
        public
        view
        returns (uint256 energy, uint256 s1, uint256 s2, uint256 cooling)
    {
        return previewOutflow(0);
    }

    function currentBaseline() external view returns (uint256) {
        return baselineOutflow;
    }

    function windowState()
        external
        view
        returns (uint256 start, uint256 withdrawn, uint256 deposited)
    {
        return (windowStart, windowWithdrawn, windowDeposited);
    }
}
