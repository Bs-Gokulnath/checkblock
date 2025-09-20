// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./AccessControl.sol";

/**
 * @title AuditLogger
 * @dev Immutable audit trail system for Track Management System
 * Maps to the AuditLog model in the backend with tamper-proof logging
 */
contract AuditLogger {
    // Reference to access control contract
    AccessControl public accessControl;

    // Audit log entry structure mapping to backend AuditLog model
    struct AuditLogEntry {
        uint256 logId;                  // Unique log ID
        address userId;                 // User who performed the action
        string action;                  // Action performed
        string tableName;               // Backend table/contract affected
        string recordId;                // Record ID that was affected
        string oldValues;               // Previous values (JSON string)
        string newValues;               // New values (JSON string)
        string ipAddress;               // IP address (from backend)
        string userAgent;               // User agent (from backend)
        uint256 timestamp;              // Block timestamp
        bytes32 dataHash;               // Hash for integrity verification
        bool exists;                    // Flag to check existence
    }

    // Critical action tracking
    struct CriticalAction {
        uint256 logId;                  // Related log ID
        string actionType;              // Type of critical action
        address approvedBy;             // Who approved the action
        uint256 approvalTimestamp;      // When it was approved
        bool requiresMultipleApprovals; // Multi-sig requirement
        address[] approvers;            // List of approvers
    }

    // State variables
    mapping(uint256 => AuditLogEntry) public auditLogs;
    mapping(address => uint256[]) public userLogs;              // User => log IDs
    mapping(string => uint256[]) public tableLogs;             // Table => log IDs
    mapping(string => uint256[]) public actionLogs;            // Action => log IDs
    mapping(uint256 => CriticalAction) public criticalActions; // Log ID => Critical action
    
    uint256 public totalLogs;
    uint256 private nextLogId = 1;

    // Critical actions that require special tracking
    mapping(string => bool) public criticalActionTypes;

    // Events for backend integration
    event AuditLogCreated(
        uint256 indexed logId,
        address indexed userId,
        string action,
        string tableName,
        uint256 timestamp
    );

    event CriticalActionLogged(
        uint256 indexed logId,
        string actionType,
        address indexed userId,
        uint256 timestamp
    );

    event CriticalActionApproved(
        uint256 indexed logId,
        address indexed approvedBy,
        uint256 timestamp
    );

    /**
     * @dev Constructor
     * @param _accessControlAddress Address of the AccessControl contract
     */
    constructor(address _accessControlAddress) {
        require(_accessControlAddress != address(0), "Invalid access control address");
        accessControl = AccessControl(_accessControlAddress);
        
        // Initialize critical action types
        criticalActionTypes["ASSET_OWNERSHIP_TRANSFER"] = true;
        criticalActionTypes["ASSET_STATUS_CHANGE_TO_FAULTY"] = true;
        criticalActionTypes["USER_ROLE_CHANGE"] = true;
        criticalActionTypes["ASSET_RETIREMENT"] = true;
        criticalActionTypes["INSPECTION_OVERRIDE"] = true;
    }

    /**
     * @dev Log an action - called by backend for all significant operations
     * @param _action Action performed
     * @param _tableName Backend table/contract affected
     * @param _recordId Record ID that was affected
     * @param _oldValues Previous values (JSON string)
     * @param _newValues New values (JSON string)
     * @param _ipAddress IP address of the user
     * @param _userAgent User agent string
     */
    function logAction(
        string memory _action,
        string memory _tableName,
        string memory _recordId,
        string memory _oldValues,
        string memory _newValues,
        string memory _ipAddress,
        string memory _userAgent
    ) external onlyAuthorized returns (uint256) {
        require(bytes(_action).length > 0, "Action cannot be empty");
        require(bytes(_tableName).length > 0, "Table name cannot be empty");

        uint256 logId = nextLogId++;
        uint256 currentTime = block.timestamp;

        // Create data hash for integrity verification
        bytes32 dataHash = keccak256(
            abi.encodePacked(
                logId,
                msg.sender,
                _action,
                _tableName,
                _recordId,
                _oldValues,
                _newValues,
                currentTime
            )
        );

        auditLogs[logId] = AuditLogEntry({
            logId: logId,
            userId: msg.sender,
            action: _action,
            tableName: _tableName,
            recordId: _recordId,
            oldValues: _oldValues,
            newValues: _newValues,
            ipAddress: _ipAddress,
            userAgent: _userAgent,
            timestamp: currentTime,
            dataHash: dataHash,
            exists: true
        });

        // Update tracking arrays
        userLogs[msg.sender].push(logId);
        tableLogs[_tableName].push(logId);
        actionLogs[_action].push(logId);
        totalLogs++;

        // Check if this is a critical action
        if (criticalActionTypes[_action]) {
            _handleCriticalAction(logId, _action);
        }

        emit AuditLogCreated(logId, msg.sender, _action, _tableName, currentTime);
        
        return logId;
    }

    /**
     * @dev Handle critical actions that require special approval
     */
    function _handleCriticalAction(uint256 _logId, string memory _action) internal {
        bool requiresMultiple = _requiresMultipleApprovals(_action);
        
        criticalActions[_logId] = CriticalAction({
            logId: _logId,
            actionType: _action,
            approvedBy: msg.sender,
            approvalTimestamp: block.timestamp,
            requiresMultipleApprovals: requiresMultiple,
            approvers: new address[](0)
        });

        criticalActions[_logId].approvers.push(msg.sender);

        emit CriticalActionLogged(_logId, _action, msg.sender, block.timestamp);
    }

    /**
     * @dev Approve a critical action (for multi-sig operations)
     * @param _logId Log ID of the critical action
     */
    function approveCriticalAction(uint256 _logId) 
        external 
        onlyRoleOrAbove(AccessControl.Role.DIVISION_ADMIN) 
    {
        require(auditLogs[_logId].exists, "Audit log does not exist");
        require(criticalActions[_logId].logId != 0, "Not a critical action");
        require(criticalActions[_logId].requiresMultipleApprovals, "Does not require multiple approvals");

        // Check if user already approved
        address[] memory approvers = criticalActions[_logId].approvers;
        for (uint256 i = 0; i < approvers.length; i++) {
            require(approvers[i] != msg.sender, "Already approved by this user");
        }

        criticalActions[_logId].approvers.push(msg.sender);

        emit CriticalActionApproved(_logId, msg.sender, block.timestamp);
    }

    /**
     * @dev Verify audit log integrity
     * @param _logId ID of the audit log to verify
     */
    function verifyLogIntegrity(uint256 _logId) external view returns (bool) {
        require(auditLogs[_logId].exists, "Audit log does not exist");
        
        AuditLogEntry memory log = auditLogs[_logId];
        
        bytes32 calculatedHash = keccak256(
            abi.encodePacked(
                log.logId,
                log.userId,
                log.action,
                log.tableName,
                log.recordId,
                log.oldValues,
                log.newValues,
                log.timestamp
            )
        );
        
        return calculatedHash == log.dataHash;
    }

    /**
     * @dev Get audit log details
     * @param _logId ID of the audit log
     */
    function getAuditLog(uint256 _logId) external view returns (AuditLogEntry memory) {
        require(auditLogs[_logId].exists, "Audit log does not exist");
        return auditLogs[_logId];
    }

    /**
     * @dev Get all logs by a user
     * @param _user User address
     */
    function getUserLogs(address _user) external view returns (uint256[] memory) {
        return userLogs[_user];
    }

    /**
     * @dev Get all logs for a table
     * @param _tableName Table name
     */
    function getTableLogs(string memory _tableName) external view returns (uint256[] memory) {
        return tableLogs[_tableName];
    }

    /**
     * @dev Get all logs for an action type
     * @param _action Action type
     */
    function getActionLogs(string memory _action) external view returns (uint256[] memory) {
        return actionLogs[_action];
    }

    /**
     * @dev Get critical action details
     * @param _logId Log ID
     */
    function getCriticalAction(uint256 _logId) external view returns (CriticalAction memory) {
        return criticalActions[_logId];
    }

    /**
     * @dev Get logs within a time range
     * @param _startTime Start timestamp
     * @param _endTime End timestamp
     * @param _offset Starting index for pagination
     * @param _limit Maximum number of results
     */
    function getLogsByTimeRange(
        uint256 _startTime,
        uint256 _endTime,
        uint256 _offset,
        uint256 _limit
    ) external view onlyRoleOrAbove(AccessControl.Role.ZONE_ADMIN) returns (uint256[] memory) {
        require(_startTime <= _endTime, "Invalid time range");
        require(_limit > 0 && _limit <= 100, "Invalid limit");

        uint256[] memory results = new uint256[](_limit);
        uint256 resultCount = 0;
        uint256 currentIndex = 0;

        for (uint256 i = 1; i <= totalLogs && resultCount < _limit; i++) {
            if (auditLogs[i].exists && 
                auditLogs[i].timestamp >= _startTime && 
                auditLogs[i].timestamp <= _endTime) {
                
                if (currentIndex >= _offset) {
                    results[resultCount] = i;
                    resultCount++;
                }
                currentIndex++;
            }
        }

        // Resize array to actual result count
        uint256[] memory finalResults = new uint256[](resultCount);
        for (uint256 i = 0; i < resultCount; i++) {
            finalResults[i] = results[i];
        }

        return finalResults;
    }

    /**
     * @dev Add new critical action type
     * @param _actionType Action type to add
     */
    function addCriticalActionType(string memory _actionType) 
        external 
        onlyRoleOrAbove(AccessControl.Role.SUPER_ADMIN) 
    {
        criticalActionTypes[_actionType] = true;
    }

    /**
     * @dev Remove critical action type
     * @param _actionType Action type to remove
     */
    function removeCriticalActionType(string memory _actionType) 
        external 
        onlyRoleOrAbove(AccessControl.Role.SUPER_ADMIN) 
    {
        criticalActionTypes[_actionType] = false;
    }

    /**
     * @dev Check if action requires multiple approvals
     */
    function _requiresMultipleApprovals(string memory _action) internal pure returns (bool) {
        return (
            keccak256(bytes(_action)) == keccak256(bytes("ASSET_OWNERSHIP_TRANSFER")) ||
            keccak256(bytes(_action)) == keccak256(bytes("USER_ROLE_CHANGE")) ||
            keccak256(bytes(_action)) == keccak256(bytes("ASSET_RETIREMENT"))
        );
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