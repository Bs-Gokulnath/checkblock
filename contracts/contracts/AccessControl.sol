// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

/**
 * @title AccessControl
 * @dev Role-based access control system for the Track Management System
 * Maps to the role field in the backend User model
 * Roles: super_admin, zone_admin, division_admin, station_supervisor, inspector, vendor, manufacturer
 */
contract AccessControl {
    // Owner of the contract
    address public owner;
    
    // Reentrancy guard
    bool private _notEntered = true;
    // Role definitions matching backend User model
    enum Role {
        NONE,           // 0 - No role assigned
        SUPER_ADMIN,    // 1 - super_admin
        ZONE_ADMIN,     // 2 - zone_admin  
        DIVISION_ADMIN, // 3 - division_admin
        STATION_SUPERVISOR, // 4 - station_supervisor
        INSPECTOR,      // 5 - inspector
        VENDOR,         // 6 - vendor
        MANUFACTURER    // 7 - manufacturer
    }

    // User structure mapping to backend User model
    struct User {
        address walletAddress;
        string email;
        Role role;
        uint256 zoneId;
        uint256 divisionId;
        uint256 stationId;
        uint256 vendorId;
        bool isActive;
        uint256 createdAt;
        uint256 lastLogin;
    }

    // State variables
    mapping(address => User) public users;
    mapping(string => address) public emailToAddress;
    mapping(address => bool) public authorizedAddresses;
    
    // Track user registrations
    address[] public userAddresses;
    uint256 public totalUsers;

    // Events for backend integration
    event UserRegistered(
        address indexed userAddress,
        string email,
        Role role,
        uint256 timestamp
    );
    
    event UserRoleUpdated(
        address indexed userAddress,
        Role oldRole,
        Role newRole,
        uint256 timestamp
    );
    
    event UserStatusChanged(
        address indexed userAddress,
        bool isActive,
        uint256 timestamp
    );

    event UserLoggedIn(
        address indexed userAddress,
        uint256 timestamp
    );

    /**
     * @dev Constructor sets the deployer as super admin
     */
    constructor() {
        owner = msg.sender;
        
        // Set deployer as super admin
        users[msg.sender] = User({
            walletAddress: msg.sender,
            email: "admin@railway.gov.in",
            role: Role.SUPER_ADMIN,
            zoneId: 0,
            divisionId: 0,
            stationId: 0,
            vendorId: 0,
            isActive: true,
            createdAt: block.timestamp,
            lastLogin: block.timestamp
        });
        
        authorizedAddresses[msg.sender] = true;
        userAddresses.push(msg.sender);
        totalUsers = 1;
    }

    /**
     * @dev Register a new user - called by backend after traditional registration
     * @param _userAddress Wallet address of the user
     * @param _email Email from backend registration
     * @param _role Role assigned in backend
     * @param _zoneId Zone ID from backend (optional)
     * @param _divisionId Division ID from backend (optional)
     * @param _stationId Station ID from backend (optional)
     * @param _vendorId Vendor ID from backend (optional)
     */
    function registerUser(
        address _userAddress,
        string memory _email,
        Role _role,
        uint256 _zoneId,
        uint256 _divisionId,
        uint256 _stationId,
        uint256 _vendorId
    ) external onlyAuthorized {
        require(_userAddress != address(0), "Invalid address");
        require(users[_userAddress].walletAddress == address(0), "User already exists");
        require(emailToAddress[_email] == address(0), "Email already registered");
        require(_role != Role.NONE, "Invalid role");

        users[_userAddress] = User({
            walletAddress: _userAddress,
            email: _email,
            role: _role,
            zoneId: _zoneId,
            divisionId: _divisionId,
            stationId: _stationId,
            vendorId: _vendorId,
            isActive: true,
            createdAt: block.timestamp,
            lastLogin: 0
        });

        emailToAddress[_email] = _userAddress;
        authorizedAddresses[_userAddress] = true;
        userAddresses.push(_userAddress);
        totalUsers++;

        emit UserRegistered(_userAddress, _email, _role, block.timestamp);
    }

    /**
     * @dev Update user role - only super admin or zone admin can do this
     * @param _userAddress Address of user to update
     * @param _newRole New role to assign
     */
    function updateUserRole(address _userAddress, Role _newRole) 
        external 
        onlyRoleOrAbove(Role.ZONE_ADMIN) 
    {
        require(users[_userAddress].walletAddress != address(0), "User not found");
        require(_newRole != Role.NONE, "Invalid role");
        
        Role oldRole = users[_userAddress].role;
        users[_userAddress].role = _newRole;
        
        emit UserRoleUpdated(_userAddress, oldRole, _newRole, block.timestamp);
    }

    /**
     * @dev Activate/deactivate user - maps to status field in backend
     * @param _userAddress Address of user to update
     * @param _isActive New status
     */
    function setUserStatus(address _userAddress, bool _isActive) 
        external 
        onlyRoleOrAbove(Role.DIVISION_ADMIN) 
    {
        require(users[_userAddress].walletAddress != address(0), "User not found");
        
        users[_userAddress].isActive = _isActive;
        authorizedAddresses[_userAddress] = _isActive;
        
        emit UserStatusChanged(_userAddress, _isActive, block.timestamp);
    }

    /**
     * @dev Record user login - called by backend auth system
     * @param _userAddress Address of user logging in
     */
    function recordLogin(address _userAddress) external onlyAuthorized {
        require(users[_userAddress].walletAddress != address(0), "User not found");
        require(users[_userAddress].isActive, "User not active");
        
        users[_userAddress].lastLogin = block.timestamp;
        emit UserLoggedIn(_userAddress, block.timestamp);
    }

    /**
     * @dev Check if user has specific role or higher
     * @param _userAddress Address to check
     * @param _requiredRole Minimum role required
     */
    function hasRoleOrAbove(address _userAddress, Role _requiredRole) 
        public 
        view 
        returns (bool) 
    {
        return users[_userAddress].isActive && 
               users[_userAddress].role != Role.NONE &&
               users[_userAddress].role <= _requiredRole; // Lower enum values = higher authority
    }

    /**
     * @dev Get user details
     * @param _userAddress Address to query
     */
    function getUser(address _userAddress) 
        external 
        view 
        returns (User memory) 
    {
        return users[_userAddress];
    }

    /**
     * @dev Get all users (for admin purposes)
     */
    function getAllUsers() external view onlyRoleOrAbove(Role.ZONE_ADMIN) returns (address[] memory) {
        return userAddresses;
    }

    // Modifiers
    modifier onlyOwner() {
        require(msg.sender == owner, "Not the owner");
        _;
    }

    modifier nonReentrant() {
        require(_notEntered, "ReentrancyGuard: reentrant call");
        _notEntered = false;
        _;
        _notEntered = true;
    }

    modifier onlyAuthorized() {
        require(authorizedAddresses[msg.sender], "Not authorized");
        _;
    }

    modifier onlyRole(Role _role) {
        require(users[msg.sender].role == _role && users[msg.sender].isActive, "Insufficient role");
        _;
    }

    modifier onlyRoleOrAbove(Role _role) {
        require(hasRoleOrAbove(msg.sender, _role), "Insufficient permissions");
        _;
    }

    modifier onlyActiveUser() {
        require(users[msg.sender].isActive, "User not active");
        _;
    }
}