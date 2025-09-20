// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./AccessControl.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

/**
 * @title AssetRegistry
 * @dev Main asset management contract for Track Management System
 * Maps to the Asset model in the backend with blockchain-verified ownership and provenance
 */
contract AssetRegistry {
    // Reentrancy guard
    bool private _notEntered = true;

    // Reference to access control contract
    AccessControl public accessControl;

    // Asset status enum matching backend model
    enum AssetStatus {
        AVAILABLE,    // available
        IN_USE,       // in_use  
        MAINTENANCE,  // maintenance
        FAULTY,       // Custom status for reported issues
        RETIRED       // Asset end of life
    }

    // Enhanced asset structure with UUID support (optimized for stack depth)
    struct Asset {
        string uuid;                    // Unique UUID from QR generation system
        string qrCode;                  // QR code identifier
        string name;                    // Asset name
        string category;                // Asset category
        AssetStatus status;             // Current status
        string location;                // Physical location
        string manufacturer;            // Manufacturer name
        uint256 installationDate;       // Installation timestamp
        bytes32 dataHash;               // Hash of all asset data for integrity
        address currentOwner;           // Current owner of the asset
        address createdBy;              // Who created the asset record
        uint256 createdAt;              // Creation timestamp
        bool exists;                    // Flag to check existence
    }

    // Asset history entry
    struct AssetHistory {
        string action;              // Action performed
        address performedBy;        // Who performed the action
        uint256 timestamp;          // When it was performed
        string remarks;             // Additional notes
    }

    // State variables
    mapping(string => Asset) public assets;                    // uuid => Asset
    mapping(string => Asset) public assetsByQr;                // qrCode => Asset  
    mapping(string => AssetHistory[]) public assetHistory;     // uuid => History array
    mapping(string => bool) public uuidExists;                 // Track UUID uniqueness
    mapping(string => bool) public qrCodeExists;               // Track QR code uniqueness
    mapping(address => string[]) public ownerAssets;           // Owner => UUIDs
    string[] public allUuids;                                   // All registered UUIDs
    uint256 public totalAssets;

    // Events for backend integration
    event AssetCreated(
        string indexed qrCode,
        string name,
        address indexed createdBy,
        uint256 timestamp
    );

    event AssetStatusChanged(
        string indexed qrCode,
        AssetStatus oldStatus,
        AssetStatus newStatus,
        address indexed changedBy,
        uint256 timestamp
    );

    event AssetOwnershipTransferred(
        string indexed qrCode,
        address indexed previousOwner,
        address indexed newOwner,
        uint256 timestamp
    );

    event AssetLocationUpdated(
        string indexed qrCode,
        string oldLocation,
        string newLocation,
        address indexed updatedBy,
        uint256 timestamp
    );

    event AssetHistoryAdded(
        string indexed qrCode,
        string action,
        address indexed performedBy,
        uint256 timestamp
    );

    /**
     * @dev Constructor
     * @param _accessControlAddress Address of the AccessControl contract
     */
    constructor(address _accessControlAddress) {
        require(_accessControlAddress != address(0), "Invalid access control address");
        accessControl = AccessControl(_accessControlAddress);
    }

    /**
     * @dev Create a new asset - called by backend when asset is registered
     * @param _qrCode Unique QR code for the asset
     * @param _name Asset name
     * @param _category Asset category
     * @param _location Installation location
     * @param _manufacturer Manufacturer name
     */
    function createAsset(
        string memory _qrCode,
        string memory _name,
        string memory _category,
        string memory _location,
        string memory _manufacturer
    ) external onlyRoleOrAbove(AccessControl.Role.STATION_SUPERVISOR) nonReentrant {
        require(bytes(_qrCode).length > 0, "QR code cannot be empty");
        require(!qrCodeExists[_qrCode], "QR code already exists");
        require(bytes(_name).length > 0, "Asset name cannot be empty");

        uint256 currentTime = block.timestamp;

        // Generate UUID for this asset using QR code and sender
        string memory assetUuid = string(abi.encodePacked(
            "uuid-", 
            Strings.toHexString(uint256(keccak256(abi.encodePacked(_qrCode, msg.sender, block.timestamp))), 32)
        ));
        
        assets[_qrCode] = Asset({
            uuid: assetUuid,
            qrCode: _qrCode,
            name: _name,
            category: _category,
            status: AssetStatus.AVAILABLE,
            location: _location,
            manufacturer: _manufacturer,
            installationDate: currentTime,
            dataHash: keccak256(abi.encodePacked(assetUuid, _qrCode, _name)),
            currentOwner: msg.sender,
            createdBy: msg.sender,
            createdAt: currentTime,
            exists: true
        });

        
        // Store in both mappings for dual access
        assets[_qrCode] = assets[_qrCode]; // Already set above
        assetsByQr[_qrCode] = assets[_qrCode]; // Same asset accessible by QR
        
        // Track existence and ownership
        uuidExists[assetUuid] = true;
        qrCodeExists[_qrCode] = true;
        ownerAssets[msg.sender].push(assetUuid); // Track by UUID
        allUuids.push(assetUuid);
        totalAssets++;

        // Add creation to history
        _addAssetHistory(_qrCode, "CREATED", "Asset created and registered");

        emit AssetCreated(_qrCode, _name, msg.sender, currentTime);
    }

    /**
     * @dev Update asset status - called by backend when status changes
     * @param _qrCode QR code of the asset
     * @param _newStatus New status to set
     * @param _remarks Optional remarks for the change
     */
    function updateAssetStatus(
        string memory _qrCode,
        AssetStatus _newStatus,
        string memory _remarks
    ) external onlyRoleOrAbove(AccessControl.Role.INSPECTOR) nonReentrant {
        require(qrCodeExists[_qrCode], "Asset does not exist");
        
        Asset storage asset = assets[_qrCode];
        AssetStatus oldStatus = asset.status;
        
        asset.status = _newStatus;
        // lastUpdated field removed from simplified struct

        // Add to history
        string memory action = string(abi.encodePacked("STATUS_CHANGED_TO_", _getStatusString(_newStatus)));
        _addAssetHistory(_qrCode, action, _remarks);

        emit AssetStatusChanged(_qrCode, oldStatus, _newStatus, msg.sender, block.timestamp);
    }

    /**
     * @dev Transfer asset ownership - called when responsibility changes
     * @param _qrCode QR code of the asset
     * @param _newOwner Address of new owner
     */
    function transferOwnership(
        string memory _qrCode,
        address _newOwner
    ) external onlyRoleOrAbove(AccessControl.Role.DIVISION_ADMIN) nonReentrant {
        require(qrCodeExists[_qrCode], "Asset does not exist");
        require(_newOwner != address(0), "Invalid new owner address");
        
        // Verify new owner is a registered user
        AccessControl.User memory newOwnerUser = accessControl.getUser(_newOwner);
        require(newOwnerUser.walletAddress != address(0), "New owner not registered");
        require(newOwnerUser.isActive, "New owner not active");

        Asset storage asset = assets[_qrCode];
        address previousOwner = asset.currentOwner;
        
        // Remove from previous owner's list
        _removeFromOwnerAssets(previousOwner, _qrCode);
        
        // Add to new owner's list
        ownerAssets[_newOwner].push(_qrCode);
        
        asset.currentOwner = _newOwner;
        // lastUpdated field removed from simplified struct

        // Add to history
        _addAssetHistory(_qrCode, "OWNERSHIP_TRANSFERRED", "Asset ownership transferred");

        emit AssetOwnershipTransferred(_qrCode, previousOwner, _newOwner, block.timestamp);
    }

    /**
     * @dev Update asset location - called when asset is moved
     * @param _qrCode QR code of the asset
     * @param _newLocation New location string
     */
    function updateLocation(
        string memory _qrCode,
        string memory _newLocation
    ) external onlyRoleOrAbove(AccessControl.Role.STATION_SUPERVISOR) nonReentrant {
        require(qrCodeExists[_qrCode], "Asset does not exist");
        require(bytes(_newLocation).length > 0, "Location cannot be empty");

        Asset storage asset = assets[_qrCode];
        string memory oldLocation = asset.location;
        
        asset.location = _newLocation;
        // lastUpdated field removed from simplified struct

        // Add to history
        _addAssetHistory(_qrCode, "LOCATION_UPDATED", string(abi.encodePacked("Moved from ", oldLocation, " to ", _newLocation)));

        emit AssetLocationUpdated(_qrCode, oldLocation, _newLocation, msg.sender, block.timestamp);
    }

    /**
     * @dev Get asset details by QR code
     * @param _qrCode QR code to query
     */
    function getAsset(string memory _qrCode) external view returns (Asset memory) {
        require(qrCodeExists[_qrCode], "Asset does not exist");
        return assets[_qrCode];
    }

    /**
     * @dev Get asset history
     * @param _qrCode QR code to query
     */
    function getAssetHistory(string memory _qrCode) external view returns (AssetHistory[] memory) {
        require(qrCodeExists[_qrCode], "Asset does not exist");
        return assetHistory[_qrCode];
    }

    /**
     * @dev Get assets owned by a specific address
     * @param _owner Owner address to query
     */
    function getAssetsByOwner(address _owner) external view returns (string[] memory) {
        return ownerAssets[_owner];
    }

    /**
     * @dev Get all QR codes (for admin purposes)
     */
    function getAllQrCodes() external view onlyRoleOrAbove(AccessControl.Role.ZONE_ADMIN) returns (string[] memory) {
        return allUuids;
    }

    /**
     * @dev Verify QR code authenticity - prevents tampering
     * @param _qrCode QR code to verify
     */
    function verifyQrCode(string memory _qrCode) external view returns (bool) {
        return qrCodeExists[_qrCode];
    }

    // Internal functions
    
    /**
     * @dev Add entry to asset history
     */
    function _addAssetHistory(
        string memory _qrCode,
        string memory _action,
        string memory _remarks
    ) internal {
        assetHistory[_qrCode].push(AssetHistory({
            action: _action,
            performedBy: msg.sender,
            timestamp: block.timestamp,
            remarks: _remarks
        }));

        emit AssetHistoryAdded(_qrCode, _action, msg.sender, block.timestamp);
    }

    /**
     * @dev Remove QR code from owner's asset list
     */
    function _removeFromOwnerAssets(address _owner, string memory _qrCode) internal {
        string[] storage ownerQrCodes = ownerAssets[_owner];
        for (uint256 i = 0; i < ownerQrCodes.length; i++) {
            if (keccak256(bytes(ownerQrCodes[i])) == keccak256(bytes(_qrCode))) {
                ownerQrCodes[i] = ownerQrCodes[ownerQrCodes.length - 1];
                ownerQrCodes.pop();
                break;
            }
        }
    }

    /**
     * @dev Convert status enum to string
     */
    function _getStatusString(AssetStatus _status) internal pure returns (string memory) {
        if (_status == AssetStatus.AVAILABLE) return "AVAILABLE";
        if (_status == AssetStatus.IN_USE) return "IN_USE";
        if (_status == AssetStatus.MAINTENANCE) return "MAINTENANCE";
        if (_status == AssetStatus.FAULTY) return "FAULTY";
        if (_status == AssetStatus.RETIRED) return "RETIRED";
        return "UNKNOWN";
    }

    // Modifiers using AccessControl
    modifier nonReentrant() {
        require(_notEntered, "ReentrancyGuard: reentrant call");
        _notEntered = false;
        _;
        _notEntered = true;
    }

    modifier onlyRoleOrAbove(AccessControl.Role _role) {
        require(accessControl.hasRoleOrAbove(msg.sender, _role), "Insufficient permissions");
        _;
    }
}