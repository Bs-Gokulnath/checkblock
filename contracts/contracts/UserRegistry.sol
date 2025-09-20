// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./AccessControl.sol";
import "./AuditLogger.sol";

/**
 * @title UserRegistry
 * @dev Extended user management with session tracking and advanced features
 * Complements AccessControl with additional blockchain-verified user operations
 */
contract UserRegistry {
    // Reference to other contracts
    AccessControl public accessControl;
    AuditLogger public auditLogger;

    // User session structure mapping to backend UserSession model
    struct UserSession {
        address userAddress;            // User wallet address
        string sessionToken;            // Session token from backend
        uint256 loginTime;              // Login timestamp
        uint256 expiryTime;             // Session expiry
        string deviceId;                // Device identifier
        string ipAddress;               // IP address
        bool isActive;                  // Session status
        uint256 lastActivity;           // Last activity timestamp
    }

    // User profile extension
    struct UserProfile {
        string employeeCode;            // Employee code
        string designation;             // Job designation
        string department;              // Department
        string phoneNumber;             // Contact number
        uint256 joinDate;               // Joining date
        uint256[] certifications;       // Certification IDs
        uint256 performanceScore;       // Performance score (0-100)
        bool isVerified;                // KYC verification status
    }

    // User permission structure
    struct UserPermission {
        string permissionName;          // Permission identifier
        bool isGranted;                 // Permission status
        uint256 grantedAt;              // When permission was granted
        address grantedBy;              // Who granted the permission
        uint256 expiresAt;              // Permission expiry (0 for permanent)
    }

    // State variables
    mapping(address => UserProfile) public userProfiles;
    mapping(address => UserSession[]) public userSessions;
    mapping(address => mapping(string => UserPermission)) public userPermissions;
    mapping(string => address) public employeeCodeToAddress;
    mapping(address => string[]) public userPermissionsList;
    
    // Session tracking
    mapping(string => address) public sessionTokenToUser;
    mapping(address => uint256) public activeSessionCount;
    
    // Performance and compliance tracking
    mapping(address => uint256[]) public userInspections;
    mapping(address => uint256) public lastTrainingDate;
    mapping(address => bool) public complianceStatus;

    uint256 public constant MAX_SESSIONS_PER_USER = 3;
    uint256 public constant SESSION_DURATION = 8 hours;

    // Events for backend integration
    event UserSessionCreated(
        address indexed userAddress,
        string sessionToken,
        uint256 loginTime,
        uint256 expiryTime
    );

    event UserSessionExpired(
        address indexed userAddress,
        string sessionToken,
        uint256 timestamp
    );

    event UserPermissionGranted(
        address indexed userAddress,
        string permission,
        address indexed grantedBy,
        uint256 timestamp
    );

    event UserPermissionRevoked(
        address indexed userAddress,
        string permission,
        address indexed revokedBy,
        uint256 timestamp
    );

    event UserProfileUpdated(
        address indexed userAddress,
        string field,
        uint256 timestamp
    );

    event ComplianceStatusChanged(
        address indexed userAddress,
        bool newStatus,
        uint256 timestamp
    );

    /**
     * @dev Constructor
     * @param _accessControlAddress Address of the AccessControl contract
     * @param _auditLoggerAddress Address of the AuditLogger contract
     */
    constructor(address _accessControlAddress, address _auditLoggerAddress) {
        require(_accessControlAddress != address(0), "Invalid access control address");
        require(_auditLoggerAddress != address(0), "Invalid audit logger address");
        
        accessControl = AccessControl(_accessControlAddress);
        auditLogger = AuditLogger(_auditLoggerAddress);
    }

    /**
     * @dev Create user profile - called by backend during user registration
     * @param _userAddress User wallet address
     * @param _employeeCode Employee code
     * @param _designation Job designation
     * @param _department Department
     * @param _phoneNumber Contact number
     */
    function createUserProfile(
        address _userAddress,
        string memory _employeeCode,
        string memory _designation,
        string memory _department,
        string memory _phoneNumber
    ) external onlyRoleOrAbove(AccessControl.Role.DIVISION_ADMIN) {
        require(_userAddress != address(0), "Invalid user address");
        require(userProfiles[_userAddress].joinDate == 0, "Profile already exists");
        require(bytes(_employeeCode).length > 0, "Employee code cannot be empty");
        require(employeeCodeToAddress[_employeeCode] == address(0), "Employee code already exists");

        userProfiles[_userAddress] = UserProfile({
            employeeCode: _employeeCode,
            designation: _designation,
            department: _department,
            phoneNumber: _phoneNumber,
            joinDate: block.timestamp,
            certifications: new uint256[](0),
            performanceScore: 50, // Default score
            isVerified: false
        });

        employeeCodeToAddress[_employeeCode] = _userAddress;
        complianceStatus[_userAddress] = true;

        // Log the action
        auditLogger.logAction(
            "USER_PROFILE_CREATED",
            "UserRegistry",
            _employeeCode,
            "",
            string(abi.encodePacked("Profile created for ", _employeeCode)),
            "",
            ""
        );

        emit UserProfileUpdated(_userAddress, "PROFILE_CREATED", block.timestamp);
    }

    /**
     * @dev Create user session - called by backend during login
     * @param _userAddress User wallet address
     * @param _sessionToken Session token from backend
     * @param _deviceId Device identifier
     * @param _ipAddress IP address
     */
    function createUserSession(
        address _userAddress,
        string memory _sessionToken,
        string memory _deviceId,
        string memory _ipAddress
    ) external onlyAuthorized returns (bool) {
        require(_userAddress != address(0), "Invalid user address");
        require(bytes(_sessionToken).length > 0, "Session token cannot be empty");
        require(activeSessionCount[_userAddress] < MAX_SESSIONS_PER_USER, "Too many active sessions");

        // Verify user exists and is active
        AccessControl.User memory user = accessControl.getUser(_userAddress);
        require(user.walletAddress != address(0) && user.isActive, "User not found or inactive");

        uint256 currentTime = block.timestamp;
        uint256 expiryTime = currentTime + SESSION_DURATION;

        UserSession memory newSession = UserSession({
            userAddress: _userAddress,
            sessionToken: _sessionToken,
            loginTime: currentTime,
            expiryTime: expiryTime,
            deviceId: _deviceId,
            ipAddress: _ipAddress,
            isActive: true,
            lastActivity: currentTime
        });

        userSessions[_userAddress].push(newSession);
        sessionTokenToUser[_sessionToken] = _userAddress;
        activeSessionCount[_userAddress]++;

        // Record login in AccessControl
        accessControl.recordLogin(_userAddress);

        emit UserSessionCreated(_userAddress, _sessionToken, currentTime, expiryTime);
        
        return true;
    }

    /**
     * @dev Expire user session - called by backend during logout or timeout
     * @param _sessionToken Session token to expire
     */
    function expireUserSession(string memory _sessionToken) external onlyAuthorized {
        address userAddress = sessionTokenToUser[_sessionToken];
        require(userAddress != address(0), "Session not found");

        UserSession[] storage sessions = userSessions[userAddress];
        for (uint256 i = 0; i < sessions.length; i++) {
            if (keccak256(bytes(sessions[i].sessionToken)) == keccak256(bytes(_sessionToken)) && 
                sessions[i].isActive) {
                sessions[i].isActive = false;
                activeSessionCount[userAddress]--;
                
                emit UserSessionExpired(userAddress, _sessionToken, block.timestamp);
                break;
            }
        }

        delete sessionTokenToUser[_sessionToken];
    }

    /**
     * @dev Grant permission to user
     * @param _userAddress User to grant permission to
     * @param _permission Permission name
     * @param _expiresAt Expiry timestamp (0 for permanent)
     */
    function grantPermission(
        address _userAddress,
        string memory _permission,
        uint256 _expiresAt
    ) external onlyRoleOrAbove(AccessControl.Role.DIVISION_ADMIN) {
        require(_userAddress != address(0), "Invalid user address");
        require(bytes(_permission).length > 0, "Permission cannot be empty");

        userPermissions[_userAddress][_permission] = UserPermission({
            permissionName: _permission,
            isGranted: true,
            grantedAt: block.timestamp,
            grantedBy: msg.sender,
            expiresAt: _expiresAt
        });

        // Add to user permissions list if not already present
        bool exists = false;
        string[] storage permissions = userPermissionsList[_userAddress];
        for (uint256 i = 0; i < permissions.length; i++) {
            if (keccak256(bytes(permissions[i])) == keccak256(bytes(_permission))) {
                exists = true;
                break;
            }
        }
        if (!exists) {
            userPermissionsList[_userAddress].push(_permission);
        }

        // Log the action
        auditLogger.logAction(
            "USER_PERMISSION_GRANTED",
            "UserRegistry",
            userProfiles[_userAddress].employeeCode,
            "",
            string(abi.encodePacked("Permission granted: ", _permission)),
            "",
            ""
        );

        emit UserPermissionGranted(_userAddress, _permission, msg.sender, block.timestamp);
    }

    /**
     * @dev Revoke permission from user
     * @param _userAddress User to revoke permission from
     * @param _permission Permission name
     */
    function revokePermission(
        address _userAddress,
        string memory _permission
    ) external onlyRoleOrAbove(AccessControl.Role.DIVISION_ADMIN) {
        require(_userAddress != address(0), "Invalid user address");
        require(userPermissions[_userAddress][_permission].isGranted, "Permission not granted");

        userPermissions[_userAddress][_permission].isGranted = false;

        // Log the action
        auditLogger.logAction(
            "USER_PERMISSION_REVOKED",
            "UserRegistry",
            userProfiles[_userAddress].employeeCode,
            "",
            string(abi.encodePacked("Permission revoked: ", _permission)),
            "",
            ""
        );

        emit UserPermissionRevoked(_userAddress, _permission, msg.sender, block.timestamp);
    }

    /**
     * @dev Update user performance score
     * @param _userAddress User address
     * @param _score New performance score (0-100)
     */
    function updatePerformanceScore(
        address _userAddress,
        uint256 _score
    ) external onlyRoleOrAbove(AccessControl.Role.STATION_SUPERVISOR) {
        require(_userAddress != address(0), "Invalid user address");
        require(_score <= 100, "Invalid score");
        require(userProfiles[_userAddress].joinDate != 0, "User profile not found");

        userProfiles[_userAddress].performanceScore = _score;

        emit UserProfileUpdated(_userAddress, "PERFORMANCE_SCORE_UPDATED", block.timestamp);
    }

    /**
     * @dev Update compliance status
     * @param _userAddress User address
     * @param _status New compliance status
     */
    function updateComplianceStatus(
        address _userAddress,
        bool _status
    ) external onlyRoleOrAbove(AccessControl.Role.DIVISION_ADMIN) {
        require(_userAddress != address(0), "Invalid user address");
        require(userProfiles[_userAddress].joinDate != 0, "User profile not found");

        complianceStatus[_userAddress] = _status;

        emit ComplianceStatusChanged(_userAddress, _status, block.timestamp);
    }

    /**
     * @dev Verify user KYC status
     * @param _userAddress User address
     */
    function verifyUser(address _userAddress) external onlyRoleOrAbove(AccessControl.Role.ZONE_ADMIN) {
        require(_userAddress != address(0), "Invalid user address");
        require(userProfiles[_userAddress].joinDate != 0, "User profile not found");

        userProfiles[_userAddress].isVerified = true;

        emit UserProfileUpdated(_userAddress, "KYC_VERIFIED", block.timestamp);
    }

    /**
     * @dev Check if user has permission
     * @param _userAddress User address
     * @param _permission Permission name
     */
    function hasPermission(address _userAddress, string memory _permission) external view returns (bool) {
        UserPermission memory perm = userPermissions[_userAddress][_permission];
        if (!perm.isGranted) return false;
        if (perm.expiresAt == 0) return true; // Permanent permission
        return block.timestamp < perm.expiresAt;
    }

    /**
     * @dev Get user profile
     * @param _userAddress User address
     */
    function getUserProfile(address _userAddress) external view returns (UserProfile memory) {
        return userProfiles[_userAddress];
    }

    /**
     * @dev Get user sessions
     * @param _userAddress User address
     */
    function getUserSessions(address _userAddress) external view returns (UserSession[] memory) {
        return userSessions[_userAddress];
    }

    /**
     * @dev Get user permissions list
     * @param _userAddress User address
     */
    function getUserPermissions(address _userAddress) external view returns (string[] memory) {
        return userPermissionsList[_userAddress];
    }

    // Modifiers using AccessControl
    modifier onlyAuthorized() {
        AccessControl.User memory user = accessControl.getUser(msg.sender);
        require(user.walletAddress != address(0) && user.isActive, "Not authorized");
        _;
    }

    modifier onlyRoleOrAbove(AccessControl.Role _role) {
        require(accessControl.hasRoleOrAbove(msg.sender, _role), "Insufficient permissions");
        _;
    }
}