// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {SpinGlassGuard, IOracleSource} from "./SpinGlassGuard.sol";

interface IERC20Asset {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

abstract contract SpinGlassERC4626Vault is SpinGlassGuard {
    error ERC4626_ZeroAmount();
    error ERC4626_InsufficientBalance();
    error ERC4626_InsufficientAllowance();
    error ERC4626_TransferFailed();
    error ERC4626_ZeroShares();

    event Deposit(address indexed caller, address indexed owner, uint256 assets, uint256 shares);
    event Withdraw(
        address indexed caller,
        address indexed receiver,
        address indexed owner,
        uint256 assets,
        uint256 shares
    );

    IERC20Asset public immutable asset;

    mapping(address => uint256) public balanceOf;
    mapping(address => mapping(address => uint256)) public allowance;
    uint256 public totalSupply;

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

    function decimals() public view virtual returns (uint8) {
        return 18;
    }

    function totalAssets() public view virtual returns (uint256) {
        return asset.balanceOf(address(this));
    }

    function convertToShares(uint256 assets) public view virtual returns (uint256) {
        uint256 supply = totalSupply;
        uint256 total = totalAssets();
        if (supply == 0 || total == 0) return assets;
        return (assets * supply) / total;
    }

    function convertToAssets(uint256 shares) public view virtual returns (uint256) {
        uint256 supply = totalSupply;
        if (supply == 0) return shares;
        return (shares * totalAssets()) / supply;
    }

    function previewDeposit(uint256 assets) public view virtual returns (uint256) {
        return convertToShares(assets);
    }

    function previewWithdraw(uint256 assets) public view virtual returns (uint256) {
        uint256 supply = totalSupply;
        uint256 total = totalAssets();
        if (supply == 0 || total == 0) return assets;
        return (assets * supply + total - 1) / total;
    }

    function approve(address spender, uint256 amount) external returns (bool) {
        allowance[msg.sender][spender] = amount;
        return true;
    }

    function deposit(uint256 assets, address receiver) public virtual returns (uint256 shares) {
        if (assets == 0) revert ERC4626_ZeroAmount();
        shares = previewDeposit(assets);
        _deposit(msg.sender, receiver, assets, shares);
    }

    function mint(uint256 shares, address receiver) public virtual returns (uint256 assets) {
        if (shares == 0) revert ERC4626_ZeroAmount();
        assets = convertToAssets(shares);
        _deposit(msg.sender, receiver, assets, shares);
    }

    function withdraw(uint256 assets, address receiver, address owner) public virtual returns (uint256 shares) {
        if (assets == 0) revert ERC4626_ZeroAmount();
        shares = previewWithdraw(assets);
        _withdraw(msg.sender, receiver, owner, assets, shares);
    }

    function redeem(uint256 shares, address receiver, address owner) public virtual returns (uint256 assets) {
        if (shares == 0) revert ERC4626_ZeroAmount();
        assets = convertToAssets(shares);
        _withdraw(msg.sender, receiver, owner, assets, shares);
    }

    function _deposit(address caller, address receiver, uint256 assets, uint256 shares) internal virtual {
        if (shares == 0) revert ERC4626_ZeroShares();
        // Checks-Effects-Interactions: update state before external token call.
        totalSupply += shares;
        balanceOf[receiver] += shares;
        _afterDeposit(assets);

        bool ok = asset.transferFrom(caller, address(this), assets);
        if (!ok) revert ERC4626_TransferFailed();

        emit Deposit(caller, receiver, assets, shares);
    }

    function _withdraw(
        address caller,
        address receiver,
        address owner,
        uint256 assets,
        uint256 shares
    ) internal virtual {
        if (caller != owner) {
            uint256 allowed = allowance[owner][caller];
            if (allowed < shares) revert ERC4626_InsufficientAllowance();
            if (allowed != type(uint256).max) allowance[owner][caller] = allowed - shares;
        }

        if (balanceOf[owner] < shares) revert ERC4626_InsufficientBalance();

        _beforeWithdraw(assets);

        balanceOf[owner] -= shares;
        totalSupply -= shares;

        bool ok = asset.transfer(receiver, assets);
        if (!ok) revert ERC4626_TransferFailed();

        emit Withdraw(caller, receiver, owner, assets, shares);
    }
}
