// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
    function transfer(address to, uint256 amount) external returns (bool);
    function balanceOf(address account) external view returns (uint256);
}

contract BovikaMiningV2Safe {
    IERC20 public token;
    address public owner;
    uint256 public constant REWARD = 50 ether;
    uint256 public constant COOLDOWN = 24 hours;

    // Total Affiliate Max 40% = 20 BVK per mining
    // L1-5 = 5% (2.5 BVK) | L6-10 = 2% (1 BVK) | L11-20 = 0.5% (0.25 BVK)

    mapping(address => uint256) public lastMine;
    mapping(address => uint256) public totalMinedByUser;
    mapping(address => address) public referrer;
    mapping(address => uint256) public pendingBonus;
    mapping(address => uint256) public totalBonusClaimed;
    mapping(address => uint256) public totalReferrals;
    mapping(address => uint256) public totalDownline;

    event Mined(address indexed user, uint256 amount);
    event BonusAdded(address indexed upline, uint256 level, uint256 amount);
    event BonusClaimed(address indexed user, uint256 amount);
    event Registered(address indexed user, address indexed referrer);

    constructor(address _token) {
        token = IERC20(_token);
        owner = msg.sender;
    }

    modifier onlyOwner() {
        require(msg.sender == owner, "Not owner");
        _;
    }

    function register(address _referrer) public {
        require(referrer[msg.sender] == address(0), "Sudah daftar");
        require(_referrer != address(0) && _referrer != msg.sender, "Referrer tidak valid");
        address check = _referrer;
        for (uint i = 0; i < 20; i++) {
            require(check != msg.sender, "Loop terdeteksi");
            if (referrer[check] == address(0)) break;
            check = referrer[check];
        }
        referrer[msg.sender] = _referrer;
        totalReferrals[_referrer]++;
        address upline = _referrer;
        for (uint i = 0; i < 20; i++) {
            if (upline == address(0)) break;
            totalDownline[upline]++;
            upline = referrer[upline];
        }
        emit Registered(msg.sender, _referrer);
    }

    function canMine(address _user) public view returns (bool) {
        return block.timestamp >= lastMine[_user] + COOLDOWN;
    }

    function mine() external {
        require(canMine(msg.sender), "Cooldown 24 jam");
        lastMine[msg.sender] = block.timestamp;
        totalMinedByUser[msg.sender] += REWARD
