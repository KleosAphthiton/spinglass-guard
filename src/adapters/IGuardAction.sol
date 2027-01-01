// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// @notice Minimal runtime guard surface consumed by host contracts
///         (ERC-4626 vaults, Uniswap v4 hooks, Euler EVK HookTargets).
interface IGuardAction {
    function beforeOutflow(uint256 amount) external;
    function afterInflow(uint256 amount) external;
}
