// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function transferFrom(address from, address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

contract DuckHuntStreak {
    IERC20 public bvkToken;
    address public owner;

    // === BEBEK HUNT ===
    uint256 public huntReward = 1 * 10**18; // 1 BVK per tap
    uint256 public maxHuntPerDay = 10;
    mapping(address => uint256) public lastHuntDay;
    mapping(address => uint256) public huntCountToday;

    // === STREAK CHECK-IN ===
    mapping(address => uint256) public streak;
    mapping(address => uint256) public lastCheckinDay;
    uint256 public totalHunters;

    event DuckTapped(address indexed user, uint256 reward, uint256 huntCount);
    event Checkin(address indexed user, uint256 streakDay, uint256 reward);

    constructor(address _bvkToken) {
        bvkToken = IERC20(_bvkToken);
        owner = msg.sender;
    }

    function _today() internal view returns (uint256) {
        return block.timestamp / 1 days;
    }

    // TAP BEBEK -> DAPET BVK
    function tapDuck() external {
        uint256 today = _today();

        if (lastHuntDay[msg.sender] != today) {
            lastHuntDay[msg.sender] = today;
            huntCountToday[msg.sender] = 0;
        }

        require(
            huntCountToday[msg.sender] < maxHuntPerDay,
            "Udah 10x tap hari ini! Besok lagi!"
        );
        require(
            bvkToken.transfer(msg.sender, huntReward),
            "Dana hunt habis, owner isi lagi!"
        );

        huntCountToday[msg.sender] += 1;
        emit DuckTapped(msg.sender, huntReward, huntCountToday[msg.sender]);
    }

    // CHECK-IN HARIAN + STREAK
    function checkin() external {
        uint256 today = _today();

        require(lastCheckinDay[msg.sender] != today, "Udah check-in hari ini!");

        if (lastCheckinDay[msg.sender] == today - 1) {
            streak[msg.sender] += 1; // lanjut streak
        } else {
            streak[msg.sender] = 1; // reset, mulai baru
        }

        lastCheckinDay[msg.sender] = today;

        uint256 reward = 0;
        if (streak[msg.sender] == 1) {
            reward = 1 * 10**18;
        } else if (streak[msg.sender] == 3) {
            reward = 5 * 10**18;
        } else if (streak[msg.sender] == 7) {
            reward = 50 * 10**18;
        } else if (streak[msg.sender] % 7 == 0) {
            reward = 50 * 10**18;
        } else {
            reward = 1 * 10**18;
        }

        if (reward > 0) {
            require(bvkToken.transfer(msg.sender, reward), "Dana streak habis!");
        }

        emit Checkin(msg.sender, streak[msg.sender], reward);
    }

    function getHuntLeft(address user) external view returns (uint256) {
        if (lastHuntDay[user] != _today()) {
            return maxHuntPerDay;
        }
        return maxHuntPerDay - huntCountToday[user];
    }

    function getStreak(address user) external view returns (uint256) {
        return streak[user];
    }

    function fund(uint256 amount) external {
        require(bvkToken.transferFrom(msg.sender, address(this), amount));
    }

    function setHuntReward(uint256 _r) external {
        require(msg.sender == owner);
        huntReward = _r;
    }
}
