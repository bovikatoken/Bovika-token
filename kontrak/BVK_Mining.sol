// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transfer(address to, uint256 value) external returns (bool);
    function transferFrom(address from, address to, uint256 value) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

contract BVK_Mining {
    IERC20 public immutable BVK;
    address public owner;

    uint256 public minStakeToMine = 1000 * 10**18;
    uint256 public baseReward = 5 * 10**18;
    uint256 public cooldown = 1 hours;
    uint256 public maxMinePerDay = 10;
    uint256 public totalMined;
    uint256 public totalMiners;

    mapping(address => uint256) public staked;
    mapping(address => uint256) public lastMineTime;
    mapping(address => uint256) public totalMinedByUser;
    mapping(address => uint256) public mineCountToday;
    mapping(address => uint256) public lastMineDay;

    modifier onlyOwner() { require(msg.sender == owner, "Bukan owner"); _; }

    constructor(address _bvkToken) {
        BVK = IERC20(_bvkToken);
        owner = msg.sender;
    }

    function fundMiningPool(uint256 _amount) external onlyOwner {
        require(BVK.transferFrom(msg.sender, address(this), _amount), "Gagal");
    }

    function stake(uint256 _amount) external {
        require(BVK.transferFrom(msg.sender, address(this), _amount), "Gagal");
        if (staked[msg.sender] == 0) totalMiners++;
        staked[msg.sender] += _amount;
    }

    function getMiningReward(address _user) public view returns (uint256) {
        if (staked[_user] < minStakeToMine) return 0;
        uint256 reward = (staked[_user] * baseReward) / minStakeToMine;
        if (reward > 100 * 10**18) reward = 100 * 10**18;
        return reward;
    }

    function mine() external {
        require(staked[msg.sender] >= minStakeToMine, "Stake dulu 1000 BVK!");
        require(block.timestamp >= lastMineTime[msg.sender] + cooldown, "Masih cooldown!");
        uint256 today = block.timestamp / 1 days;
        if (lastMineDay[msg.sender] != today) { mineCountToday[msg.sender] = 0; lastMineDay[msg.sender] = today; }
        require(mineCountToday[msg.sender] < maxMinePerDay, "Max hari ini!");
        uint256 reward = getMiningReward(msg.sender);
        require(BVK.balanceOf(address(this)) >= reward + 1, "Pool habis!");
        lastMineTime[msg.sender] = block.timestamp;
        mineCountToday[msg.sender]++;
        totalMinedByUser[msg.sender] += reward;
        totalMined += reward;
        require(BVK.transfer(msg.sender, reward), "Gagal");
    }

    function unstake() external {
        uint256 amount = staked[msg.sender];
        require(amount > 0, "Gak ada stake");
        staked[msg.sender] = 0;
        require(BVK.transfer(msg.sender, amount), "Gagal");
    }

    function canMine(address _user) external view returns (bool) {
        return staked[_user] >= minStakeToMine && block.timestamp >= lastMineTime[_user] + cooldown;
    }
}
