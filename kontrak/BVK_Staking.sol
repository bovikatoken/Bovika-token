// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transfer(address to, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

contract BVK_Staking {
    IERC20 public immutable BVK;
    address public owner;
    uint256 public rewardRatePerYear = 10;
    uint256 public totalStaked;

    mapping(address => uint256) public staked;
    mapping(address => uint256) public lastClaimTime;
    mapping(address => uint256) public pendingReward;

    modifier onlyOwner() { require(msg.sender == owner, "Bukan owner"); _; }

    constructor(address _bvkToken) {
        BVK = IERC20(_bvkToken);
        owner = msg.sender;
    }

    function fundRewardPool(uint256 _amount) external onlyOwner {
        require(BVK.transferFrom(msg.sender, address(this), _amount), "Gagal");
    }

    function _updateReward(address _user) internal {
        if (staked[_user] > 0) {
            uint256 duration = block.timestamp - lastClaimTime[_user];
            uint256 reward = (staked[_user] * rewardRatePerYear * duration) / (100 * 365 days);
            pendingReward[_user] += reward;
        }
        lastClaimTime[_user] = block.timestamp;
    }

    function earned(address _user) external view returns (uint256) {
        if (staked[_user] == 0) return pendingReward[_user];
        uint256 duration = block.timestamp - lastClaimTime[_user];
        return pendingReward[_user] + (staked[_user] * rewardRatePerYear * duration) / (100 * 365 days);
    }

    function stake(uint256 _amount) external {
        require(_amount > 0, "Nol");
        _updateReward(msg.sender);
        require(BVK.transferFrom(msg.sender, address(this), _amount), "Gagal");
        staked[msg.sender] += _amount;
        totalStaked += _amount;
    }

    function claim() external {
        _updateReward(msg.sender);
        uint256 reward = pendingReward[msg.sender];
        require(reward > 0, "Belum ada reward");
        pendingReward[msg.sender] = 0;
        require(BVK.transfer(msg.sender, reward), "Gagal");
    }

    function unstake() external {
        uint256 amount = staked[msg.sender];
        require(amount > 0, "Gak ada stake");
        _updateReward(msg.sender);
        uint256 reward = pendingReward[msg.sender];
        staked[msg.sender] = 0;
        pendingReward[msg.sender] = 0;
        totalStaked -= amount;
        require(BVK.transfer(msg.sender, amount + reward), "Gagal");
    }
}
