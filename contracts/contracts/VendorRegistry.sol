// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "./AccessControl.sol";

/**
 * @title VendorRegistry
 * @dev Vendor management contract for Track Management System
 * Maps to the Vendor model in the backend with blockchain verification
 */
contract VendorRegistry {
    // Reentrancy guard
    bool private _notEntered = true;

    // Reference to access control contract
    AccessControl public accessControl;

    // Vendor status enum matching backend model
    enum VendorStatus {
        PENDING,     // pending
        ACTIVE,      // active
        BLACKLISTED  // blacklisted
    }

    // Vendor structure mapping to backend Vendor model
    struct Vendor {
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
        string accountNumber;
        string ifscCode;
        string accountType;
        string website;
        uint256 rating; // 0-100 scale
        string licenseNumber;
        uint256 licenseExpiryDate;
        string gstin;
        string panNumber;
        VendorStatus status;
        bool isVerified;
        address walletAddress;
        uint256 createdAt;
        bool exists;
    }

    // State variables
    mapping(address => Vendor) public vendors;                    // walletAddress => Vendor
    mapping(string => address) public emailToVendor;             // email => walletAddress
    mapping(string => address) public gstinToVendor;             // GSTIN => walletAddress
    mapping(string => address) public panToVendor;               // PAN => walletAddress
    address[] public allVendors;                                  // All vendor addresses
    uint256 public totalVendors;

    // Events for backend integration
    event VendorRegistered(
        address indexed vendorAddress,
        string name,
        string email,
        uint256 timestamp
    );

    event VendorStatusChanged(
        address indexed vendorAddress,
        VendorStatus oldStatus,
        VendorStatus newStatus,
        uint256 timestamp
    );

    event VendorVerified(
        address indexed vendorAddress,
        address indexed verifiedBy,
        uint256 timestamp
    );

    event VendorRatingUpdated(
        address indexed vendorAddress,
        uint256 oldRating,
        uint256 newRating,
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
     * @dev Register a new vendor
     * @param _name Vendor name
     * @param _contactPerson Contact person name
     * @param _phone Phone number
     * @param _email Email address
     * @param _streetAddress Street address
     * @param _city City
     * @param _state State
     * @param _country Country
     * @param _pincode PIN code
     * @param _gstin GST identification number
     * @param _panNumber PAN number
     * @param _licenseNumber License number
     * @param _licenseExpiryYears License validity in years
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
    ) external nonReentrant {
        require(bytes(_name).length > 0, "Vendor name cannot be empty");
        require(bytes(_email).length > 0, "Email cannot be empty");
        require(!vendors[msg.sender].exists, "Vendor already registered");
        require(emailToVendor[_email] == address(0), "Email already registered");
        
        if (bytes(_gstin).length > 0) {
            require(gstinToVendor[_gstin] == address(0), "GSTIN already registered");
            gstinToVendor[_gstin] = msg.sender;
        }
        
        if (bytes(_panNumber).length > 0) {
            require(panToVendor[_panNumber] == address(0), "PAN already registered");
            panToVendor[_panNumber] = msg.sender;
        }

        uint256 currentTime = block.timestamp;
        uint256 licenseExpiry = currentTime + (_licenseExpiryYears * 365 days);

        vendors[msg.sender] = Vendor({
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
            accountNumber: "",
            ifscCode: "",
            accountType: "",
            website: "",
            rating: 0,
            licenseNumber: _licenseNumber,
            licenseExpiryDate: licenseExpiry,
            gstin: _gstin,
            panNumber: _panNumber,
            status: VendorStatus.PENDING,
            isVerified: false,
            walletAddress: msg.sender,
            createdAt: currentTime,
            exists: true
        });

        emailToVendor[_email] = msg.sender;
        allVendors.push(msg.sender);
        totalVendors++;

        emit VendorRegistered(msg.sender, _name, _email, currentTime);
    }

    /**
     * @dev Update vendor bank details
     * @param _bankName Bank name
     * @param _accountNumber Account number
     * @param _ifscCode IFSC code
     * @param _accountType Account type
     */
    function updateBankDetails(
        string memory _bankName,
        string memory _accountNumber,
        string memory _ifscCode,
        string memory _accountType
    ) external {
        require(vendors[msg.sender].exists, "Vendor not registered");
        
        Vendor storage vendor = vendors[msg.sender];
        vendor.bankName = _bankName;
        vendor.accountNumber = _accountNumber;
        vendor.ifscCode = _ifscCode;
        vendor.accountType = _accountType;
    }

    /**
     * @dev Update vendor website
     * @param _website Website URL
     */
    function updateWebsite(string memory _website) external {
        require(vendors[msg.sender].exists, "Vendor not registered");
        vendors[msg.sender].website = _website;
    }

    /**
     * @dev Update vendor status - only by admins
     * @param _vendorAddress Vendor address
     * @param _newStatus New status
     */
    function updateVendorStatus(
        address _vendorAddress,
        VendorStatus _newStatus
    ) external onlyRoleOrAbove(AccessControl.Role.ZONE_ADMIN) {
        require(vendors[_vendorAddress].exists, "Vendor not registered");
        
        VendorStatus oldStatus = vendors[_vendorAddress].status;
        vendors[_vendorAddress].status = _newStatus;

        emit VendorStatusChanged(_vendorAddress, oldStatus, _newStatus, block.timestamp);
    }

    /**
     * @dev Verify vendor - only by admins
     * @param _vendorAddress Vendor address to verify
     */
    function verifyVendor(address _vendorAddress) 
        external 
        onlyRoleOrAbove(AccessControl.Role.ZONE_ADMIN) 
    {
        require(vendors[_vendorAddress].exists, "Vendor not registered");
        require(!vendors[_vendorAddress].isVerified, "Vendor already verified");
        
        vendors[_vendorAddress].isVerified = true;
        vendors[_vendorAddress].status = VendorStatus.ACTIVE;

        emit VendorVerified(_vendorAddress, msg.sender, block.timestamp);
    }

    /**
     * @dev Update vendor rating
     * @param _vendorAddress Vendor address
     * @param _rating New rating (0-100)
     */
    function updateVendorRating(
        address _vendorAddress,
        uint256 _rating
    ) external onlyRoleOrAbove(AccessControl.Role.STATION_SUPERVISOR) {
        require(vendors[_vendorAddress].exists, "Vendor not registered");
        require(_rating <= 100, "Rating must be between 0-100");
        
        uint256 oldRating = vendors[_vendorAddress].rating;
        vendors[_vendorAddress].rating = _rating;

        emit VendorRatingUpdated(_vendorAddress, oldRating, _rating, block.timestamp);
    }

    /**
     * @dev Get vendor details
     * @param _vendorAddress Vendor address
     */
    function getVendor(address _vendorAddress) external view returns (Vendor memory) {
        require(vendors[_vendorAddress].exists, "Vendor not registered");
        return vendors[_vendorAddress];
    }

    /**
     * @dev Get vendor by email
     * @param _email Vendor email
     */
    function getVendorByEmail(string memory _email) external view returns (Vendor memory) {
        address vendorAddress = emailToVendor[_email];
        require(vendorAddress != address(0), "Vendor not found");
        return vendors[vendorAddress];
    }

    /**
     * @dev Get all vendors - admin only
     */
    function getAllVendors() external view onlyRoleOrAbove(AccessControl.Role.ZONE_ADMIN) returns (address[] memory) {
        return allVendors;
    }

    /**
     * @dev Get vendors by status
     * @param _status Status to filter by
     */
    function getVendorsByStatus(VendorStatus _status) 
        external 
        view 
        onlyRoleOrAbove(AccessControl.Role.STATION_SUPERVISOR)
        returns (address[] memory) 
    {
        uint256 count = 0;
        
        // First pass: count matching vendors
        for (uint256 i = 0; i < allVendors.length; i++) {
            if (vendors[allVendors[i]].status == _status) {
                count++;
            }
        }
        
        // Second pass: populate result array
        address[] memory result = new address[](count);
        uint256 index = 0;
        for (uint256 i = 0; i < allVendors.length; i++) {
            if (vendors[allVendors[i]].status == _status) {
                result[index] = allVendors[i];
                index++;
            }
        }
        
        return result;
    }

    /**
     * @dev Check if vendor is verified and active
     * @param _vendorAddress Vendor address to check
     */
    function isVendorVerifiedAndActive(address _vendorAddress) external view returns (bool) {
        if (!vendors[_vendorAddress].exists) return false;
        return vendors[_vendorAddress].isVerified && vendors[_vendorAddress].status == VendorStatus.ACTIVE;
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