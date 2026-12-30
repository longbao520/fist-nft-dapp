// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transfer(address to, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

/// @title FistSwap Pool
/// @notice Simple AMM pool: FIST <-> native BNB, constant product, 0.3% fee to LPs.
/// @dev No owner, no admin functions. LP shares are internal accounting.
contract FistSwapPool {
    IERC20 public immutable fist;
    uint256 public reserveFist;
    uint256 public reserveBnb;
    uint256 public totalShares;
    mapping(address => uint256) public sharesOf;
    bool private _locked;

    event LiquidityAdded(address indexed user, uint256 fistIn, uint256 bnbIn, uint256 shares);
    event LiquidityRemoved(address indexed user, uint256 fistOut, uint256 bnbOut, uint256 shares);
    event Swap(address indexed user, bool bnbToFist, uint256 amountIn, uint256 amountOut);

    modifier nonReentrant() {
        require(!_locked, "reentrant");
        _locked = true;
        _;
        _locked = false;
    }

    constructor(address fistToken) {
        require(fistToken != address(0), "zero address");
        fist = IERC20(fistToken);
    }

    function _sqrt(uint256 y) private pure returns (uint256 z) {
        if (y > 3) {
            z = y;
            uint256 x = y / 2 + 1;
            while (x < z) { z = x; x = (y / x + x) / 2; }
        } else if (y != 0) { z = 1; }
    }

    /// @notice Add liquidity. First deposit sets the price.
    function addLiquidity(uint256 fistAmount) external payable nonReentrant returns (uint256 shares) {
        require(fistAmount > 0 && msg.value > 0, "zero amount");
        if (totalShares == 0) {
            shares = _sqrt(fistAmount * msg.value);
            require(shares > 1000, "too small");
        } else {
            uint256 s1 = fistAmount * totalShares / reserveFist;
            uint256 s2 = msg.value * totalShares / reserveBnb;
            shares = s1 < s2 ? s1 : s2;
            require(shares > 0, "too small");
        }
        require(fist.transferFrom(msg.sender, address(this), fistAmount), "FIST transfer failed");
        reserveFist += fistAmount;
        reserveBnb += msg.value;
        totalShares += shares;
        sharesOf[msg.sender] += shares;
        emit LiquidityAdded(msg.sender, fistAmount, msg.value, shares);
    }

    function removeLiquidity(uint256 shares) external nonReentrant returns (uint256 fistOut, uint256 bnbOut) {
        require(shares > 0 && sharesOf[msg.sender] >= shares, "not enough shares");
        fistOut = shares * reserveFist / totalShares;
        bnbOut = shares * reserveBnb / totalShares;
        sharesOf[msg.sender] -= shares;
        totalShares -= shares;
        reserveFist -= fistOut;
        reserveBnb -= bnbOut;
        require(fist.transfer(msg.sender, fistOut), "FIST transfer failed");
        (bool ok, ) = msg.sender.call{value: bnbOut}("");
        require(ok, "BNB transfer failed");
        emit LiquidityRemoved(msg.sender, fistOut, bnbOut, shares);
    }

    function getAmountOut(uint256 amountIn, uint256 reserveIn, uint256 reserveOut) public pure returns (uint256) {
        require(amountIn > 0 && reserveIn > 0 && reserveOut > 0, "no liquidity");
        uint256 inWithFee = amountIn * 997;
        return inWithFee * reserveOut / (reserveIn * 1000 + inWithFee);
    }

    function quoteBnbToFist(uint256 bnbIn) external view returns (uint256) {
        return getAmountOut(bnbIn, reserveBnb, reserveFist);
    }

    function quoteFistToBnb(uint256 fistIn) external view returns (uint256) {
        return getAmountOut(fistIn, reserveFist, reserveBnb);
    }

    function swapBnbForFist(uint256 minFistOut) external payable nonReentrant returns (uint256 fistOut) {
        fistOut = getAmountOut(msg.value, reserveBnb, reserveFist);
        require(fistOut >= minFistOut, "slippage");
        reserveBnb += msg.value;
        reserveFist -= fistOut;
        require(fist.transfer(msg.sender, fistOut), "FIST transfer failed");
        emit Swap(msg.sender, true, msg.value, fistOut);
    }

    function swapFistForBnb(uint256 fistIn, uint256 minBnbOut) external nonReentrant returns (uint256 bnbOut) {
        bnbOut = getAmountOut(fistIn, reserveFist, reserveBnb);
        require(bnbOut >= minBnbOut, "slippage");
        require(fist.transferFrom(msg.sender, address(this), fistIn), "FIST transfer failed");
        reserveFist += fistIn;
        reserveBnb -= bnbOut;
        (bool ok, ) = msg.sender.call{value: bnbOut}("");
        require(ok, "BNB transfer failed");
        emit Swap(msg.sender, false, fistIn, bnbOut);
    }
}
