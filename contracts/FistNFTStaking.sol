// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transfer(address to, uint256 value) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

interface IERC721 {
    function ownerOf(uint256 tokenId) external view returns (address);
    function transferFrom(address from, address to, uint256 tokenId) external;
}

/// @title Fist NFT Staking
/// @notice Stake FNFT, earn FIST from a pre-funded reward pool.
/// @dev No owner, no admin withdrawal: nobody can take staked NFTs or
///      the reward pool. Rewards stop when the pool runs dry.
contract FistNFTStaking {
    IERC20 public immutable fist;
    IERC721 public immutable fnft;
    uint256 public immutable rewardPerDay; // FIST (18 decimals) per NFT per day

    mapping(uint256 => address) public stakerOf; // tokenId -> staker
    mapping(address => uint256) public stakedCount;
    mapping(address => uint256) private _accrued;
    mapping(address => uint256) private _lastUpdate;
    uint256 public totalStaked;

    bool private _locked;

    event Staked(address indexed user, uint256 indexed tokenId);
    event Unstaked(address indexed user, uint256 indexed tokenId);
    event Claimed(address indexed user, uint256 amount);

    modifier nonReentrant() {
        require(!_locked, "reentrant");
        _locked = true;
        _;
        _locked = false;
    }

    constructor(address fistToken, address fnftToken, uint256 rewardPerDay_) {
        require(fistToken != address(0) && fnftToken != address(0), "zero address");
        fist = IERC20(fistToken);
        fnft = IERC721(fnftToken);
        rewardPerDay = rewardPerDay_;
    }

    function _earned(address user) private view returns (uint256) {
        uint256 count = stakedCount[user];
        uint256 earned = _accrued[user];
        if (count > 0 && _lastUpdate[user] > 0) {
            earned += (block.timestamp - _lastUpdate[user]) * rewardPerDay * count / 1 days;
        }
        return earned;
    }

    function pendingRewards(address user) public view returns (uint256) {
        uint256 earned = _earned(user);
        uint256 pool = fist.balanceOf(address(this));
        return earned > pool ? pool : earned;
    }

    function _update(address user) private {
        _accrued[user] = _earned(user);
        _lastUpdate[user] = block.timestamp;
    }

    function stake(uint256 tokenId) external nonReentrant {
        require(fnft.ownerOf(tokenId) == msg.sender, "not your NFT");
        _update(msg.sender);
        stakerOf[tokenId] = msg.sender;
        stakedCount[msg.sender] += 1;
        totalStaked += 1;
        fnft.transferFrom(msg.sender, address(this), tokenId);
        emit Staked(msg.sender, tokenId);
    }

    function unstake(uint256 tokenId) external nonReentrant {
        require(stakerOf[tokenId] == msg.sender, "not staked by you");
        _update(msg.sender);
        delete stakerOf[tokenId];
        stakedCount[msg.sender] -= 1;
        totalStaked -= 1;
        fnft.transferFrom(address(this), msg.sender, tokenId);
        emit Unstaked(msg.sender, tokenId);
    }

    function claim() external nonReentrant {
        _update(msg.sender);
        uint256 amount = pendingRewards(msg.sender);
        require(amount > 0, "nothing to claim");
        _accrued[msg.sender] -= amount;
        require(fist.transfer(msg.sender, amount), "transfer failed");
        emit Claimed(msg.sender, amount);
    }
}
