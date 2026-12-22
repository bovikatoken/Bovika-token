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

    uint256 public baseReward = 50 * 10**18;
    uint256 public cooldown = 24 hours;
    uint256 public totalMined;
    uint256 public totalMiners;

    mapping(address => uint256) public lastMineTime;
    mapping(address => uint256) public totalMinedByUser;
    mapping(address => bool) public hasMined;

    modifier onlyOwner() { require(msg.sender == owner, "Bukan owner"); _; }

    constructor(address _bvkToken) {
        BVK = IERC20(_bvkToken);
        owner = msg.sender;
    }

    function fundMiningPool(uint256 _amount) external onlyOwner {
        require(BVK.transferFrom(msg.sender, address(this), _amount), "Gagal");
    }

    function mine() external {
        require(block.timestamp >= lastMineTime[msg.sender] + cooldown, "Tunggu 24 jam!");
        require(BVK.balanceOf(address(this)) >= baseReward, "Pool habis!");

        if (!hasMined[msg.sender]) {
            hasMined[msg.sender] = true;
            totalMiners++;
        }

        lastMineTime[msg.sender] = block.timestamp;
        totalMinedByUser[msg.sender] += baseReward;
        totalMined += baseReward;
        require(BVK.transfer(msg.sender, baseReward), "Gagal");
    }

    function canMine(address _user) external view returns (bool) {
        return block.timestamp >= lastMineTime[_user] + cooldown;
    }

    function nextMineTime(address _user) external view returns (uint256) {
        return lastMineTime[_user] + cooldown;
    }
}
