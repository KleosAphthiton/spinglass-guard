// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {SpinGlassGuard, IOracleSource} from "../SpinGlassGuard.sol";
import {IGuardAction} from "./IGuardAction.sol";

/// @title SpinGlassActionGuard
/// @notice Concrete adapter exposing SpinGlassGuard checks to host contracts that
///         call the guard externally (ERC-4626 wrappers, Uniswap v4 hooks, EVK HookTargets).
/// @dev    Hosts must call beforeOutflow(amount) before any asset transfer/burn and
///         afterInflow(amount) after deposits. No custody, no admin keys.
contract SpinGlassActionGuard is SpinGlassGuard, IGuardAction {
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

    /// @inheritdoc IGuardAction
    function beforeOutflow(uint256 amount) external override {
        _beforeWithdraw(amount);
    }

    /// @inheritdoc IGuardAction
    function afterInflow(uint256 amount) external override {
        _afterDeposit(amount);
    }

    /// @notice Convenience view: preview guard state if `amount` were withdrawn now.
    function preview(uint256 amount)
        external
        view
        returns (uint256 energy, uint256 s1, uint256 s2, uint256 cooling)
    {
        return previewOutflow(amount);
    }
}
