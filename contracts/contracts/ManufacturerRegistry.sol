// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./AccessControl.sol";

/**
 * @title ManufacturerRegistry
 * @dev Manufacturer management contract for Track Management System
 * Maps to the Manufacturer model in the backend with blockchain verification
 */
contract ManufacturerRegistry {
    // Reentrancy guard
    bool private _notEntered = true;

    // Reference to access control contract
    AccessControl public accessControl;

    // Manufacturer status enum matching backend model
    enum ManufacturerStatus {
        PENDING,  // pending
        APPROVED, // approved
        REVOKED   // revoked
    }

    // Manufacturer structure mapping to backend Manufacturer model
    struct Manufacturer {
        string name;
        string contactPerson;
        string phone;
        string email;
        string streetAddress;
        string city;
        string state;
        string country;
        string pincode;
        string bankName;
        string licenseNo;
        ManufacturerStatus status;
        address walletAddress;
        uint256 createdAt;
        bool exists;
    }

    // State variables
    mapping(address => Manufacturer) public manufacturers;           // walletAddress => Manufacturer
    mapping(string => address) public emailToManufacturer;          // email => walletAddress
    mapping(string => address) public licenseToManufacturer;        // license => walletAddress
    address[] public allManufacturers;                              // All manufacturer addresses
    uint256 public totalManufacturers;

    // Events for backend integration
    event ManufacturerRegistered(
        address indexed manufacturerAddress,
        string name,
        string email,
        uint256 timestamp
    );

    event ManufacturerStatusChanged(
        address indexed manufacturerAddress,
        ManufacturerStatus oldStatus,
        ManufacturerStatus newStatus,
        uint256 timestamp
    );

    event ManufacturerApproved(
        address indexed manufacturerAddress,
        address indexed approvedBy,
        uint256 timestamp
    );

    event ManufacturerRevoked(
        address indexed manufacturerAddress,
        address indexed revokedBy,
        string reason,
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
     * @dev Register a new manufacturer
     * @param _name Manufacturer name
     * @param _contactPerson Contact person name
     * @param _phone Phone number
     * @param _email Email address
     * @param _streetAddress Street address
     * @param _city City
     * @param _state State
     * @param _country Country
     * @param _pincode PIN code
     * @param _licenseNo Manufacturing license number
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
    ) external nonReentrant {
        require(bytes(_name).length > 0, "Manufacturer name cannot be empty");
        require(bytes(_email).length > 0, "Email cannot be empty");
        require(bytes(_licenseNo).length > 0, "License number cannot be empty");
        require(!manufacturers[msg.sender].exists, "Manufacturer already registered");
        require(emailToManufacturer[_email] == address(0), "Email already registered");
        require(licenseToManufacturer[_licenseNo] == address(0), "License number already registered");

        uint256 currentTime = block.timestamp;

        manufacturers[msg.sender] = Manufacturer({
            name: _name,
            contactPerson: _contactPerson,
            phone: _phone,
            email: _email,
            streetAddress: _streetAddress,
            city: _city,
            state: _state,
            country: _country,
            pincode: _pincode,
            bankName: "",
            licenseNo: _licenseNo,
            status: ManufacturerStatus.PENDING,
            walletAddress: msg.sender,
            createdAt: currentTime,
            exists: true
        });

        emailToManufacturer[_email] = msg.sender;
        licenseToManufacturer[_licenseNo] = msg.sender;
        allManufacturers.push(msg.sender);
        totalManufacturers++;

        emit ManufacturerRegistered(msg.sender, _name, _email, currentTime);
    }

    /**
     * @dev Update manufacturer bank details
     * @param _bankName Bank name
     */
    function updateBankName(string memory _bankName) external {
        require(manufacturers[msg.sender].exists, "Manufacturer not registered");
        manufacturers[msg.sender].bankName = _bankName;
    }

    /**
     * @dev Approve manufacturer - only by zone admin or above
     * @param _manufacturerAddress Manufacturer address to approve
     */
    function approveManufacturer(address _manufacturerAddress) 
        external 
        onlyRoleOrAbove(AccessControl.Role.ZONE_ADMIN) 
    {
        require(manufacturers[_manufacturerAddress].exists, "Manufacturer not registered");
        require(manufacturers[_manufacturerAddress].status == ManufacturerStatus.PENDING, "Manufacturer not in pending status");
        
        ManufacturerStatus oldStatus = manufacturers[_manufacturerAddress].status;
        manufacturers[_manufacturerAddress].status = ManufacturerStatus.APPROVED;

        emit ManufacturerStatusChanged(_manufacturerAddress, oldStatus, ManufacturerStatus.APPROVED, block.timestamp);
        emit ManufacturerApproved(_manufacturerAddress, msg.sender, block.timestamp);
    }

    /**
     * @dev Revoke manufacturer approval - only by zone admin or above
     * @param _manufacturerAddress Manufacturer address to revoke
     * @param _reason Reason for revocation
     */
    function revokeManufacturer(
        address _manufacturerAddress,
        string memory _reason
    ) external onlyRoleOrAbove(AccessControl.Role.ZONE_ADMIN) {
        require(manufacturers[_manufacturerAddress].exists, "Manufacturer not registered");
        require(manufacturers[_manufacturerAddress].status != ManufacturerStatus.REVOKED, "Manufacturer already revoked");
        
        ManufacturerStatus oldStatus = manufacturers[_manufacturerAddress].status;
        manufacturers[_manufacturerAddress].status = ManufacturerStatus.REVOKED;

        emit ManufacturerStatusChanged(_manufacturerAddress, oldStatus, ManufacturerStatus.REVOKED, block.timestamp);
        emit ManufacturerRevoked(_manufacturerAddress, msg.sender, _reason, block.timestamp);
    }

    /**
     * @dev Update manufacturer status - only by zone admin or above
     * @param _manufacturerAddress Manufacturer address
     * @param _newStatus New status
     */
    function updateManufacturerStatus(
        address _manufacturerAddress,
        ManufacturerStatus _newStatus
    ) external onlyRoleOrAbove(AccessControl.Role.ZONE_ADMIN) {
        require(manufacturers[_manufacturerAddress].exists, "Manufacturer not registered");
        
        ManufacturerStatus oldStatus = manufacturers[_manufacturerAddress].status;
        manufacturers[_manufacturerAddress].status = _newStatus;

        emit ManufacturerStatusChanged(_manufacturerAddress, oldStatus, _newStatus, block.timestamp);
    }

    /**
     * @dev Get manufacturer details
     * @param _manufacturerAddress Manufacturer address
     */
    function getManufacturer(address _manufacturerAddress) external view returns (Manufacturer memory) {
        require(manufacturers[_manufacturerAddress].exists, "Manufacturer not registered");
        return manufacturers[_manufacturerAddress];
    }

    /**
     * @dev Get manufacturer by email
     * @param _email Manufacturer email
     */
    function getManufacturerByEmail(string memory _email) external view returns (Manufacturer memory) {
        address manufacturerAddress = emailToManufacturer[_email];
        require(manufacturerAddress != address(0), "Manufacturer not found");
        return manufacturers[manufacturerAddress];
    }

    /**
     * @dev Get manufacturer by license number
     * @param _licenseNo License number
     */
    function getManufacturerByLicense(string memory _licenseNo) external view returns (Manufacturer memory) {
        address manufacturerAddress = licenseToManufacturer[_licenseNo];
        require(manufacturerAddress != address(0), "Manufacturer not found");
        return manufacturers[manufacturerAddress];
    }

    /**
     * @dev Get all manufacturers - admin only
     */
    function getAllManufacturers() external view onlyRoleOrAbove(AccessControl.Role.ZONE_ADMIN) returns (address[] memory) {
        return allManufacturers;
    }

    /**
     * @dev Get manufacturers by status
     * @param _status Status to filter by
     */
    function getManufacturersByStatus(ManufacturerStatus _status) 
        external 
        view 
        onlyRoleOrAbove(AccessControl.Role.STATION_SUPERVISOR)
        returns (address[] memory) 
    {
        uint256 count = 0;
        
        // First pass: count matching manufacturers
        for (uint256 i = 0; i < allManufacturers.length; i++) {
            if (manufacturers[allManufacturers[i]].status == _status) {
                count++;
            }
        }
        
        // Second pass: populate result array
        address[] memory result = new address[](count);
        uint256 index = 0;
        for (uint256 i = 0; i < allManufacturers.length; i++) {
            if (manufacturers[allManufacturers[i]].status == _status) {
                result[index] = allManufacturers[i];
                index++;
            }
        }
        
        return result;
    }

    /**
     * @dev Check if manufacturer is approved
     * @param _manufacturerAddress Manufacturer address to check
     */
    function isManufacturerApproved(address _manufacturerAddress) external view returns (bool) {
        if (!manufacturers[_manufacturerAddress].exists) return false;
        return manufacturers[_manufacturerAddress].status == ManufacturerStatus.APPROVED;
    }

    /**
     * @dev Get approved manufacturers only
     */
    function getApprovedManufacturers() external view returns (address[] memory) {
        return this.getManufacturersByStatus(ManufacturerStatus.APPROVED);
    }

    // Modifiers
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