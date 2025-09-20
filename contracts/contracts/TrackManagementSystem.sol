// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./AccessControl.sol";
import "./AssetRegistry.sol";
import "./InspectionRecords.sol";
import "./AuditLogger.sol";
import "./UserRegistry.sol";
import "./VendorRegistry.sol";
import "./ManufacturerRegistry.sol";

/**
 * @title TrackManagementSystem
 * @dev Main contract that orchestrates the entire Track Management System
 * This contract serves as the entry point and coordinator for all blockchain operations
 */
contract TrackManagementSystem {
    // Contract instances
    AccessControl public accessControl;
    AssetRegistry public assetRegistry;
    InspectionRecords public inspectionRecords;
    AuditLogger public auditLogger;
    UserRegistry public userRegistry;
    VendorRegistry public vendorRegistry;
    ManufacturerRegistry public manufacturerRegistry;

    // System configuration
    struct SystemConfig {
        string systemName;
        string version;
        address admin;
        bool isActive;
        uint256 deployedAt;
        uint256 lastUpdated;
    }

    SystemConfig public systemConfig;

    // Integration status tracking
    mapping(string => bool) public integratedSystems;
    mapping(address => bool) public authorizedBackendServices;

    // System events
    event SystemDeployed(
        address indexed admin,
        string systemName,
        string version,
        uint256 timestamp
    );

    event SystemConfigUpdated(
        string field,
        address indexed updatedBy,
        uint256 timestamp
    );

    event BackendServiceAuthorized(
        address indexed serviceAddress,
        address indexed authorizedBy,
        uint256 timestamp
    );

    event EmergencyShutdown(
        address indexed initiatedBy,
        string reason,
        uint256 timestamp
    );

    /**
     * @dev Constructor - deploys all system contracts
     * @param _systemName Name of the track management system
     * @param _version System version
     */
    constructor(string memory _systemName, string memory _version) {
        // Deploy AccessControl first as it's needed by other contracts
        accessControl = new AccessControl();
        
        // Deploy AuditLogger
        auditLogger = new AuditLogger(address(accessControl));
        
        // Deploy AssetRegistry
        assetRegistry = new AssetRegistry(address(accessControl));
        
        // Deploy InspectionRecords
        inspectionRecords = new InspectionRecords(
            address(accessControl), 
            address(assetRegistry)
        );
        
        // Deploy UserRegistry
        userRegistry = new UserRegistry(
            address(accessControl), 
            address(auditLogger)
        );

        // Deploy VendorRegistry
        vendorRegistry = new VendorRegistry(address(accessControl));
        
        // Deploy ManufacturerRegistry
        manufacturerRegistry = new ManufacturerRegistry(address(accessControl));

        // Initialize system configuration
        systemConfig = SystemConfig({
            systemName: _systemName,
            version: _version,
            admin: msg.sender,
            isActive: true,
            deployedAt: block.timestamp,
            lastUpdated: block.timestamp
        });

        // Authorize this contract to interact with all subsystems
        authorizedBackendServices[address(this)] = true;
        authorizedBackendServices[msg.sender] = true;

        emit SystemDeployed(msg.sender, _systemName, _version, block.timestamp);
    }

    /**
     * @dev Register a new user in the system (combines AccessControl and UserRegistry)
     * @param _userAddress User wallet address
     * @param _email User email
     * @param _role User role
     * @param _employeeCode Employee code
     * @param _designation Job designation
     * @param _department Department
     * @param _phoneNumber Phone number
     * @param _zoneId Zone ID (optional)
     * @param _divisionId Division ID (optional)
     * @param _stationId Station ID (optional)
     */
    function registerUser(
        address _userAddress,
        string memory _email,
        AccessControl.Role _role,
        string memory _employeeCode,
        string memory _designation,
        string memory _department,
        string memory _phoneNumber,
        uint256 _zoneId,
        uint256 _divisionId,
        uint256 _stationId
    ) external onlyAuthorizedBackend {
        // Register in AccessControl
        accessControl.registerUser(
            _userAddress,
            _email,
            _role,
            _zoneId,
            _divisionId,
            _stationId,
            0 // vendorId
        );

        // Create user profile in UserRegistry
        userRegistry.createUserProfile(
            _userAddress,
            _employeeCode,
            _designation,
            _department,
            _phoneNumber
        );

        // Log the complete registration
        auditLogger.logAction(
            "USER_REGISTERED",
            "TrackManagementSystem",
            _employeeCode,
            "",
            string(abi.encodePacked("User registered: ", _email)),
            "",
            ""
        );
    }

    /**
     * @dev Complete asset creation flow (AssetRegistry + AuditLogger)
     * @param _qrCode Unique QR code
     * @param _name Asset name
     * @param _category Asset category
     * @param _location Location
     * @param _manufacturer Manufacturer
     */
    function createAssetComplete(
        string memory _qrCode,
        string memory _name,
        string memory _category,
        string memory _location,
        string memory _manufacturer
    ) external onlyAuthorizedBackend {
        // Create asset in registry
        assetRegistry.createAsset(
            _qrCode,
            _name,
            _category,
            _location,
            _manufacturer
        );

        // Log asset creation
        auditLogger.logAction(
            "ASSET_CREATED",
            "AssetRegistry",
            _qrCode,
            "",
            string(abi.encodePacked("Asset created: ", _name)),
            "",
            ""
        );
    }

    /**
     * @dev Complete inspection flow (InspectionRecords + AssetRegistry + AuditLogger)
     * @param _assetQrCode Asset QR code
     * @param _condition Inspection condition
     * @param _remarks Inspector remarks
     * @param _location Inspection location
     */
    function performInspectionComplete(
        string memory _assetQrCode,
        InspectionRecords.InspectionCondition _condition,
        string memory _remarks,
        string memory _location
    ) external onlyAuthorizedBackend returns (uint256) {
        // Record inspection
        uint256 inspectionId = inspectionRecords.recordInspection(
            _assetQrCode,
            _condition,
            _remarks,
            _location
        );

        // Update asset status if needed
        if (_condition == InspectionRecords.InspectionCondition.FAULTY) {
            assetRegistry.updateAssetStatus(
                _assetQrCode,
                AssetRegistry.AssetStatus.FAULTY,
                "Status updated based on inspection"
            );
        }

        // Log the complete inspection
        auditLogger.logAction(
            "INSPECTION_PERFORMED",
            "InspectionRecords",
            string(abi.encodePacked(inspectionId)),
            "",
            string(abi.encodePacked("Inspection performed on asset: ", _assetQrCode)),
            "",
            ""
        );

        return inspectionId;
    }

    /**
     * @dev Get complete asset information (from multiple contracts)
     * @param _qrCode Asset QR code
     */
    function getCompleteAssetInfo(string memory _qrCode) 
        external 
        view 
        returns (
            AssetRegistry.Asset memory asset,
            uint256[] memory inspectionIds,
            InspectionRecords.InspectionRecord memory latestInspection
        ) 
    {
        // Get asset from registry
        asset = assetRegistry.getAsset(_qrCode);
        
        // Get inspection history
        inspectionIds = inspectionRecords.getAssetInspections(_qrCode);
        
        // Get latest inspection if exists
        if (inspectionIds.length > 0) {
            latestInspection = inspectionRecords.getLatestInspection(_qrCode);
        }
    }

    /**
     * @dev Get user complete profile (from multiple contracts)
     * @param _userAddress User address
     */
    function getCompleteUserInfo(address _userAddress)
        external
        view
        returns (
            AccessControl.User memory user,
            UserRegistry.UserProfile memory profile,
            string[] memory permissions
        )
    {
        user = accessControl.getUser(_userAddress);
        profile = userRegistry.getUserProfile(_userAddress);
        permissions = userRegistry.getUserPermissions(_userAddress);
    }

    /**
     * @dev Authorize backend service to interact with contracts
     * @param _serviceAddress Backend service address
     */
    function authorizeBackendService(address _serviceAddress) 
        external 
        onlyRole(AccessControl.Role.SUPER_ADMIN) 
    {
        require(_serviceAddress != address(0), "Invalid service address");
        authorizedBackendServices[_serviceAddress] = true;
        
        emit BackendServiceAuthorized(_serviceAddress, msg.sender, block.timestamp);
    }

    /**
     * @dev Revoke backend service authorization
     * @param _serviceAddress Backend service address
     */
    function revokeBackendService(address _serviceAddress) 
        external 
        onlyRole(AccessControl.Role.SUPER_ADMIN) 
    {
        authorizedBackendServices[_serviceAddress] = false;
    }

    /**
     * @dev Emergency shutdown - disable all system operations
     * @param _reason Reason for shutdown
     */
    function emergencyShutdown(string memory _reason) 
        external 
        onlyRole(AccessControl.Role.SUPER_ADMIN) 
    {
        systemConfig.isActive = false;
        systemConfig.lastUpdated = block.timestamp;
        
        emit EmergencyShutdown(msg.sender, _reason, block.timestamp);
    }

    /**
     * @dev Reactivate system after emergency shutdown
     */
    function reactivateSystem() external onlyRole(AccessControl.Role.SUPER_ADMIN) {
        systemConfig.isActive = true;
        systemConfig.lastUpdated = block.timestamp;
    }

    /**
     * @dev Update system version
     * @param _newVersion New version string
     */
    function updateSystemVersion(string memory _newVersion) 
        external 
        onlyRole(AccessControl.Role.SUPER_ADMIN) 
    {
        systemConfig.version = _newVersion;
        systemConfig.lastUpdated = block.timestamp;
        
        emit SystemConfigUpdated("VERSION", msg.sender, block.timestamp);
    }

    /**
     * @dev Get all contract addresses for backend integration
     */
    function getContractAddresses() 
        external 
        view 
        returns (
            address accessControlAddr,
            address assetRegistryAddr,
            address inspectionRecordsAddr,
            address auditLoggerAddr,
            address userRegistryAddr
        ) 
    {
        return (
            address(accessControl),
            address(assetRegistry),
            address(inspectionRecords),
            address(auditLogger),
            address(userRegistry)
        );
    }

    // === Vendor Management Functions ===

    /**
     * @dev Register a new vendor through the system
     */
    function registerVendor(
        string memory _name,
        string memory _contactPerson,
        string memory _phone,
        string memory _email,
        string memory _streetAddress,
        string memory _city,
        string memory _state,
        string memory _country,
        string memory _pincode,
        string memory _gstin,
        string memory _panNumber,
        string memory _licenseNumber,
        uint256 _licenseExpiryYears
    ) external {
        vendorRegistry.registerVendor(
            _name, _contactPerson, _phone, _email,
            _streetAddress, _city, _state, _country, _pincode,
            _gstin, _panNumber, _licenseNumber, _licenseExpiryYears
        );
    }

    /**
     * @dev Approve vendor (admin only)
     */
    function approveVendor(address _vendorAddress) 
        external 
        onlyRole(AccessControl.Role.ZONE_ADMIN) 
    {
        vendorRegistry.updateVendorStatus(_vendorAddress, VendorRegistry.VendorStatus.ACTIVE);
        vendorRegistry.verifyVendor(_vendorAddress);
    }

    // === Manufacturer Management Functions ===

    /**
     * @dev Register a new manufacturer through the system
     */
    function registerManufacturer(
        string memory _name,
        string memory _contactPerson,
        string memory _phone,
        string memory _email,
        string memory _streetAddress,
        string memory _city,
        string memory _state,
        string memory _country,
        string memory _pincode,
        string memory _licenseNo
    ) external {
        manufacturerRegistry.registerManufacturer(
            _name, _contactPerson, _phone, _email,
            _streetAddress, _city, _state, _country, _pincode, _licenseNo
        );
    }

    /**
     * @dev Approve manufacturer (admin only)
     */
    function approveManufacturer(address _manufacturerAddress) 
        external 
        onlyRole(AccessControl.Role.ZONE_ADMIN) 
    {
        manufacturerRegistry.approveManufacturer(_manufacturerAddress);
    }

    /**
     * @dev Check system health status
     */
    function getSystemStatus() 
        external 
        view 
        returns (
            bool isSystemActive,
            uint256 totalUsers,
            uint256 totalAssets,
            uint256 totalInspections,
            uint256 totalAuditLogs,
            uint256 totalVendors,
            uint256 totalManufacturers
        ) 
    {
        isSystemActive = systemConfig.isActive;
        totalUsers = accessControl.totalUsers();
        totalAssets = assetRegistry.totalAssets();
        totalInspections = inspectionRecords.totalInspections();
        totalAuditLogs = auditLogger.totalLogs();
        totalVendors = vendorRegistry.totalVendors();
        totalManufacturers = manufacturerRegistry.totalManufacturers();
    }

    // Modifiers
    modifier onlyAuthorizedBackend() {
        require(authorizedBackendServices[msg.sender], "Unauthorized backend service");
        require(systemConfig.isActive, "System is not active");
        _;
    }

    modifier onlyRole(AccessControl.Role _role) {
        require(accessControl.hasRoleOrAbove(msg.sender, _role), "Insufficient role");
        require(systemConfig.isActive, "System is not active");
        _;
    }

    modifier systemActive() {
        require(systemConfig.isActive, "System is not active");
        _;
    }
}