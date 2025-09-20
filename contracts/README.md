# Track Management System - Blockchain Smart Contracts

This folder contains Solidity smart contracts that implement the blockchain layer for the Track Management System. These contracts work alongside the existing Node.js + MongoDB backend to provide immutable records, tamper-proof auditing, and decentralized verification.

## Architecture Overview

The blockchain layer consists of 5 main contracts that map to your backend functionality:

### 1. AccessControl.sol
**Purpose**: Role-based access control and user management
**Maps to**: `models/User.js`, `controllers/authController.js`

**Key Features**:
- User registration with wallet address mapping
- Role management (super_admin, zone_admin, division_admin, station_supervisor, inspector, vendor, manufacturer)
- Session tracking and login verification
- Hierarchical permission system

**Backend Integration**:
```javascript
// After traditional user registration in your backend
const userAddress = req.body.walletAddress;
await accessControlContract.registerUser(
    userAddress,
    user.email,
    user.role,
    user.zoneId || 0,
    user.divisionId || 0,
    user.stationId || 0,
    user.vendorId || 0
);
```

### 2. AssetRegistry.sol
**Purpose**: Asset ownership, provenance, and lifecycle management
**Maps to**: `models/assets/Asset.js`, `routes/Asset.js`

**Key Features**:
- Immutable asset creation with QR code verification
- Ownership tracking and transfer
- Status management (available, in_use, maintenance, faulty, retired)
- Complete asset history and provenance

**Backend Integration**:
```javascript
// When creating an asset in your backend
await assetRegistryContract.createAsset(
    asset.qrCode,
    asset.name,
    asset.category,
    asset.location,
    asset.manufacturer,
    asset.batchNumber,
    asset.expectedLifeYears,
    warrantyYears
);
```

### 3. InspectionRecords.sol
**Purpose**: Tamper-proof inspection logging
**Maps to**: `models/assets/Inspection.js`, inspection routes

**Key Features**:
- Immutable inspection records with data integrity hashing
- Inspector verification and authorization
- Maintenance recommendations based on inspections
- Asset condition tracking over time

**Backend Integration**:
```javascript
// After QR scan and inspection in your mobile app
const inspectionId = await inspectionContract.recordInspection(
    qrCode,
    condition, // GOOD, NEEDS_REPAIR, FAULTY, CRITICAL
    remarks,
    location
);
```

### 4. AuditLogger.sol
**Purpose**: Comprehensive audit trail for all operations
**Maps to**: `models/AuditLog.js`

**Key Features**:
- Immutable logging of all critical operations
- Data integrity verification with cryptographic hashing
- Critical action tracking with multi-signature requirements
- Time-range queries for compliance reporting

**Backend Integration**:
```javascript
// Log any significant action
await auditLoggerContract.logAction(
    "ASSET_STATUS_CHANGED",
    "Asset",
    assetId,
    JSON.stringify(oldValues),
    JSON.stringify(newValues),
    req.ip,
    req.get('User-Agent')
);
```

### 5. UserRegistry.sol
**Purpose**: Extended user management and session tracking
**Maps to**: `models/UserSession.js`, user profile management

**Key Features**:
- User profile management with KYC verification
- Session tracking with device and IP logging
- Permission management system
- Performance and compliance tracking

### 6. TrackManagementSystem.sol
**Purpose**: Main orchestrator contract
**Function**: Coordinates all contracts and provides unified interface

## Integration with Your Backend

### 1. Contract Deployment
Deploy the contracts using Hardhat (setup separately):
```bash
npx hardhat run scripts/deploy.js --network <your-network>
```

### 2. Backend Configuration
Add contract addresses to your backend environment:
```javascript
// config/blockchain.js
module.exports = {
    networkUrl: process.env.BLOCKCHAIN_RPC_URL,
    contracts: {
        trackManagementSystem: process.env.TRACK_MANAGEMENT_CONTRACT,
        accessControl: process.env.ACCESS_CONTROL_CONTRACT,
        assetRegistry: process.env.ASSET_REGISTRY_CONTRACT,
        inspectionRecords: process.env.INSPECTION_RECORDS_CONTRACT,
        auditLogger: process.env.AUDIT_LOGGER_CONTRACT,
        userRegistry: process.env.USER_REGISTRY_CONTRACT
    }
};
```

### 3. Backend Service Integration
Create a blockchain service in your backend:
```javascript
// services/blockchainService.js
const { ethers } = require('ethers');
const TrackManagementSystemABI = require('../contracts/abi/TrackManagementSystem.json');

class BlockchainService {
    constructor() {
        this.provider = new ethers.providers.JsonRpcProvider(config.networkUrl);
        this.contract = new ethers.Contract(
            config.contracts.trackManagementSystem,
            TrackManagementSystemABI,
            this.provider
        );
    }

    async registerUser(userData) {
        // Implementation
    }

    async createAsset(assetData) {
        // Implementation
    }

    async recordInspection(inspectionData) {
        // Implementation
    }
}
```

### 4. Modified Backend Routes

Update your existing routes to include blockchain operations:

```javascript
// routes/Asset.js - Modified QR scan route
router.get("/:qrCode", auth, async (req, res) => {
    try {
        // Existing database query
        const asset = await Asset.findOne({ qrCode: req.params.qrCode });
        
        // Verify with blockchain
        const isValid = await blockchainService.verifyQrCode(req.params.qrCode);
        if (!isValid) {
            return res.status(400).json({ message: "Invalid or tampered QR code" });
        }

        // Get blockchain asset data for additional verification
        const blockchainAsset = await blockchainService.getAsset(req.params.qrCode);
        
        // Continue with existing logic...
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});

// Modified inspection logging
router.post("/:qrCode/inspection", auth, async (req, res) => {
    try {
        // Existing database operation
        const asset = await Asset.findOne({ qrCode: req.params.qrCode });
        const inspection = new Inspection({
            asset: asset._id,
            inspector: req.user.id,
            condition: req.body.condition,
            remarks: req.body.remarks,
        });
        await inspection.save();

        // Record on blockchain for immutability
        const blockchainInspectionId = await blockchainService.recordInspection({
            qrCode: req.params.qrCode,
            condition: req.body.condition,
            remarks: req.body.remarks,
            location: req.body.location,
            inspector: req.user.walletAddress
        });

        res.json({ 
            success: true, 
            inspection,
            blockchainInspectionId 
        });
    } catch (error) {
        res.status(500).json({ error: error.message });
    }
});
```

## Security Features

### 1. Access Control
- Role-based permissions matching your backend user roles
- Multi-signature requirements for critical operations
- Wallet address verification for all operations

### 2. Data Integrity
- Cryptographic hashing of all records
- Tamper detection through hash verification
- Immutable audit trails

### 3. QR Code Security
- Blockchain verification prevents QR code duplication
- Asset authenticity guaranteed through smart contract validation

## Benefits for Your System

### 1. Immutable Records
- Inspection results cannot be altered once recorded
- Complete asset history is permanent and verifiable
- Audit compliance with tamper-proof logs

### 2. Fraud Prevention
- QR code authenticity verification
- Inspector authorization and verification
- Asset ownership and transfer tracking

### 3. Decentralized Trust
- No single point of failure for critical records
- Verifiable by external auditors and stakeholders
- Transparent and auditable operations

### 4. Compliance & Reporting
- Immutable audit trails for regulatory compliance
- Time-range queries for compliance reporting
- Cryptographically verifiable data integrity

## Smart Contract Events

The contracts emit events that your backend can listen to:

```javascript
// Event listener example
contract.on('AssetCreated', (qrCode, name, createdBy, timestamp) => {
    console.log(`New asset created: ${qrCode} by ${createdBy}`);
    // Update frontend, send notifications, etc.
});

contract.on('InspectionRecorded', (inspectionId, qrCode, inspector, condition, timestamp) => {
    console.log(`Inspection ${inspectionId} recorded for asset ${qrCode}`);
    // Trigger maintenance workflows if needed
});
```

## Gas Optimization

The contracts are designed for efficiency:
- Batch operations where possible
- Optimized data structures
- Event-based data retrieval to minimize on-chain storage costs

## Next Steps

1. **Setup Hardhat**: Configure Hardhat framework for deployment
2. **Deploy Contracts**: Deploy to your chosen network (testnet first)
3. **Backend Integration**: Integrate contracts with your existing Node.js backend
4. **Testing**: Comprehensive testing of the integrated system
5. **Migration**: Gradual migration of existing data to blockchain where appropriate

## Contract Addresses (After Deployment)

```javascript
// Add these to your environment variables after deployment
TRACK_MANAGEMENT_CONTRACT=0x...
ACCESS_CONTROL_CONTRACT=0x...
ASSET_REGISTRY_CONTRACT=0x...
INSPECTION_RECORDS_CONTRACT=0x...
AUDIT_LOGGER_CONTRACT=0x...
USER_REGISTRY_CONTRACT=0x...
```

The contracts are designed to complement your existing backend, not replace it. Critical operations are recorded on blockchain for immutability while maintaining the flexibility and performance of your MongoDB database for day-to-day operations.