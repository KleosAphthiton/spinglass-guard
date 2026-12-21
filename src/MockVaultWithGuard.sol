// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {SpinGlassGuard, IOracleSource} from "./SpinGlassGuard.sol";

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address) external view returns (uint256);
}

contract MockVaultWithGuard is SpinGlassGuard {
    IERC20 public immutable asset;
    mapping(address => uint256) public shares;
    uint256 public totalShares;
    uint256 public totalAssets;

    constructor(
        IERC20 asset_,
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
    {
        asset = asset_;
    }

    function deposit(uint256 amount) external {
        require(amount > 0, "zero");
        asset.transferFrom(msg.sender, address(this), amount);
        shares[msg.sender] += amount;
        totalShares += amount;
        totalAssets += amount;
        _afterDeposit(amount);
    }

    function withdraw(uint256 amount) external {
        require(shares[msg.sender] >= amount, "insufficient shares");
        _beforeWithdraw(amount);
        shares[msg.sender] -= amount;
        totalShares -= amount;
        totalAssets -= amount;
        asset.transfer(msg.sender, amount);
    }
}
