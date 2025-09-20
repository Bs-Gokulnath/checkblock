// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./AccessControl.sol";
import "./AssetRegistry.sol";

/**
 * @title InspectionRecords
 * @dev Immutable inspection logging system for Track Management System
 * Maps to the Inspection model in the backend with tampe            if (condition == InspectionCondition.GOOD) goodConditions++;
            else if (condition == InspectionCondition.NEEDS_REPAIR) needsRepairConditions++;
            else if (condition == InspectionCondition.FAULTY) faultyConditions++;oof records
 */
contract InspectionRecords {
    // Reference to other contracts
    AccessControl public accessControl;
    AssetRegistry public assetRegistry;

    // Inspection condition enum matching backend model
    enum InspectionCondition {
        GOOD,           // Good condition
        NEEDS_REPAIR,   // Needs Repair  
        FAULTY          // Faulty
    }

    // Inspection record structure mapping to backend Inspection model
    struct InspectionRecord {
        uint256 inspectionId;           // Unique inspection ID
        string assetQrCode;             // Asset QR code being inspected
        address inspector;              // Inspector wallet address
        InspectionCondition condition;  // Inspection result
        string remarks;                 // Inspection remarks
        uint256 timestamp;              // Inspection timestamp
        string location;                // Location of inspection
        bytes32 dataHash;               // Hash of inspection data for integrity
        bool exists;                    // Flag to check existence
    }

    // Maintenance recommendation structure
    struct MaintenanceRecommendation {
        uint256 inspectionId;           // Related inspection ID
        string recommendationType;     // Type of maintenance needed
        uint256 urgencyLevel;          // 1-5 (5 being most urgent)
        string description;             // Detailed description
        uint256 estimatedCost;         // Estimated cost in wei
        uint256 recommendedBy;         // Inspector ID
        uint256 timestamp;             // Recommendation timestamp
    }

    // State variables
    mapping(uint256 => InspectionRecord) public inspections;
    mapping(string => uint256[]) public assetInspections;      // QR code => inspection IDs
    mapping(address => uint256[]) public inspectorRecords;    // Inspector => inspection IDs
    mapping(uint256 => MaintenanceRecommendation[]) public maintenanceRecommendations;
    
    uint256 public totalInspections;
    uint256 private nextInspectionId = 1;

    // Events for backend integration
    event InspectionRecorded(
        uint256 indexed inspectionId,
        string indexed assetQrCode,
        address indexed inspector,
        InspectionCondition condition,
        uint256 timestamp
    );

    event MaintenanceRecommended(
        uint256 indexed inspectionId,
        string recommendationType,
        uint256 urgencyLevel,
        uint256 timestamp
    );

    event InspectionVerified(
        uint256 indexed inspectionId,
        address indexed verifiedBy,
        uint256 timestamp
    );

    /**
     * @dev Constructor
     * @param _accessControlAddress Address of the AccessControl contract
     * @param _assetRegistryAddress Address of the AssetRegistry contract
     */
    constructor(address _accessControlAddress, address _assetRegistryAddress) {
        require(_accessControlAddress != address(0), "Invalid access control address");
        require(_assetRegistryAddress != address(0), "Invalid asset registry address");
        
        accessControl = AccessControl(_accessControlAddress);
        assetRegistry = AssetRegistry(_assetRegistryAddress);
    }

    /**
     * @dev Record a new inspection - called by backend after QR scan and inspection
     * @param _assetQrCode QR code of the inspected asset
     * @param _condition Inspection result
     * @param _remarks Inspector remarks
     * @param _location Location where inspection was performed
     */
    function recordInspection(
        string memory _assetQrCode,
        InspectionCondition _condition,
        string memory _remarks,
        string memory _location
    ) external onlyRole(AccessControl.Role.INSPECTOR) returns (uint256) {
        require(assetRegistry.verifyQrCode(_assetQrCode), "Asset does not exist");
        require(bytes(_location).length > 0, "Location cannot be empty");

        uint256 inspectionId = nextInspectionId++;
        uint256 currentTime = block.timestamp;

        // Create data hash for integrity verification
        bytes32 dataHash = keccak256(
            abi.encodePacked(
                inspectionId,
                _assetQrCode,
                msg.sender,
                uint8(_condition),
                _remarks,
                _location,
                currentTime
            )
        );

        inspections[inspectionId] = InspectionRecord({
            inspectionId: inspectionId,
            assetQrCode: _assetQrCode,
            inspector: msg.sender,
            condition: _condition,
            remarks: _remarks,
            timestamp: currentTime,
            location: _location,
            dataHash: dataHash,
            exists: true
        });

        // Update tracking arrays
        assetInspections[_assetQrCode].push(inspectionId);
        inspectorRecords[msg.sender].push(inspectionId);
        totalInspections++;

        // Update asset status in AssetRegistry if needed
        // Auto-update asset status based on inspection condition
        if (_condition == InspectionCondition.FAULTY) {
            // This would trigger backend to update asset status
            // Backend should call AssetRegistry.updateAssetStatus()
        }

        emit InspectionRecorded(inspectionId, _assetQrCode, msg.sender, _condition, currentTime);
        
        return inspectionId;
    }

    /**
     * @dev Add maintenance recommendation based on inspection
     * @param _inspectionId ID of the inspection
     * @param _recommendationType Type of maintenance needed
     * @param _urgencyLevel Urgency level (1-5)
     * @param _description Detailed description
     * @param _estimatedCost Estimated cost in wei
     */
    function addMaintenanceRecommendation(
        uint256 _inspectionId,
        string memory _recommendationType,
        uint256 _urgencyLevel,
        string memory _description,
        uint256 _estimatedCost
    ) external onlyRole(AccessControl.Role.INSPECTOR) {
        require(inspections[_inspectionId].exists, "Inspection does not exist");
        require(inspections[_inspectionId].inspector == msg.sender, "Not the original inspector");
        require(_urgencyLevel >= 1 && _urgencyLevel <= 5, "Invalid urgency level");
        require(bytes(_recommendationType).length > 0, "Recommendation type cannot be empty");

        maintenanceRecommendations[_inspectionId].push(MaintenanceRecommendation({
            inspectionId: _inspectionId,
            recommendationType: _recommendationType,
            urgencyLevel: _urgencyLevel,
            description: _description,
            estimatedCost: _estimatedCost,
            recommendedBy: 0, // This would be inspector ID from backend
            timestamp: block.timestamp
        }));

        emit MaintenanceRecommended(_inspectionId, _recommendationType, _urgencyLevel, block.timestamp);
    }

    /**
     * @dev Verify inspection integrity - check if data has been tampered with
     * @param _inspectionId ID of the inspection to verify
     */
    function verifyInspectionIntegrity(uint256 _inspectionId) external view returns (bool) {
        require(inspections[_inspectionId].exists, "Inspection does not exist");
        
        InspectionRecord memory record = inspections[_inspectionId];
        
        bytes32 calculatedHash = keccak256(
            abi.encodePacked(
                record.inspectionId,
                record.assetQrCode,
                record.inspector,
                uint8(record.condition),
                record.remarks,
                record.location,
                record.timestamp
            )
        );
        
        return calculatedHash == record.dataHash;
    }

    /**
     * @dev Get inspection details
     * @param _inspectionId ID of the inspection
     */
    function getInspection(uint256 _inspectionId) external view returns (InspectionRecord memory) {
        require(inspections[_inspectionId].exists, "Inspection does not exist");
        return inspections[_inspectionId];
    }

    /**
     * @dev Get all inspections for an asset
     * @param _assetQrCode QR code of the asset
     */
    function getAssetInspections(string memory _assetQrCode) external view returns (uint256[] memory) {
        return assetInspections[_assetQrCode];
    }

    /**
     * @dev Get all inspections by an inspector
     * @param _inspector Inspector address
     */
    function getInspectorRecords(address _inspector) external view returns (uint256[] memory) {
        return inspectorRecords[_inspector];
    }

    /**
     * @dev Get maintenance recommendations for an inspection
     * @param _inspectionId ID of the inspection
     */
    function getMaintenanceRecommendations(uint256 _inspectionId) 
        external 
        view 
        returns (MaintenanceRecommendation[] memory) 
    {
        return maintenanceRecommendations[_inspectionId];
    }

    /**
     * @dev Get latest inspection for an asset
     * @param _assetQrCode QR code of the asset
     */
    function getLatestInspection(string memory _assetQrCode) 
        external 
        view 
        returns (InspectionRecord memory) 
    {
        uint256[] memory inspectionIds = assetInspections[_assetQrCode];
        require(inspectionIds.length > 0, "No inspections found for asset");
        
        // Return the most recent inspection (last in array)
        uint256 latestId = inspectionIds[inspectionIds.length - 1];
        return inspections[latestId];
    }

    /**
     * @dev Get inspection statistics for an asset
     * @param _assetQrCode QR code of the asset
     */
    function getAssetInspectionStats(string memory _assetQrCode) 
        external 
        view 
        returns (
            uint256 totalInspections_,
            uint256 goodConditions,
            uint256 needsRepair,
            uint256 faultyConditions,
            uint256 lastInspectionDate
        ) 
    {
        uint256[] memory inspectionIds = assetInspections[_assetQrCode];
        totalInspections_ = inspectionIds.length;
        
        if (totalInspections_ == 0) {
            return (0, 0, 0, 0, 0);
        }
        
        for (uint256 i = 0; i < totalInspections_; i++) {
            InspectionCondition condition = inspections[inspectionIds[i]].condition;
            
            if (condition == InspectionCondition.GOOD) goodConditions++;
            else if (condition == InspectionCondition.NEEDS_REPAIR) needsRepair++;
            else if (condition == InspectionCondition.FAULTY) faultyConditions++;
        }
        
        // Get latest inspection date
        lastInspectionDate = inspections[inspectionIds[totalInspections_ - 1]].timestamp;
    }

    // Modifiers using AccessControl
    modifier onlyRole(AccessControl.Role _role) {
        require(accessControl.hasRoleOrAbove(msg.sender, _role), "Insufficient permissions");
        _;
    }

    modifier onlyRoleOrAbove(AccessControl.Role _role) {
        require(accessControl.hasRoleOrAbove(msg.sender, _role), "Insufficient permissions");
        _;
    }
}