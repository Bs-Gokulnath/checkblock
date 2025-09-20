# Blockchain Integration Documentation

## Overview

This document describes the complete blockchain integration for the Track Management System backend. The system uses **ethers.js v6** to interact with Hardhat-deployed smart contracts for asset management, user registry, and inspection records.

## 🏗️ Architecture

### Dual Storage Strategy
- **MongoDB**: Primary database for performance and complex queries
- **Blockchain**: Immutable storage for critical data verification and audit trails
- **Synchronization**: All critical operations are stored in both systems

### Smart Contracts Integration
1. **AssetRegistry**: Manages railway assets (tracks, signals, etc.)
2. **UserRegistry**: Handles user registration and role-based access
3. **InspectionRecords**: Stores inspection data for audit trails

## 🔗 Blockchain Service (`services/blockchainService.js`)

### Core Features
- **Singleton Pattern**: Single instance managing all blockchain connections
- **Error Handling**: Comprehensive error handling with fallback mechanisms
- **Transaction Management**: Automatic transaction confirmation waiting
- **Gas Optimization**: Efficient gas usage for transactions

### Key Methods

#### Asset Management
```javascript
// Create asset on blockchain
await blockchainService.createAsset(assetData);

// Update asset status
await blockchainService.updateAssetStatus(assetId, status, notes);

// Verify asset data integrity
await blockchainService.verifyAssetData(assetId);
```

#### User Management
```javascript
// Register user on blockchain
await blockchainService.registerUser(userData);

// Verify user data
await blockchainService.verifyUserData(userId);
```

#### Inspection Management
```javascript
// Create inspection record
await blockchainService.createInspection(inspectionData);

// Get inspections by asset
await blockchainService.getInspectionsByAsset(assetId);

// Verify inspection integrity
await blockchainService.verifyInspectionData(inspectionId);
```

## 📊 API Endpoints

### Authentication Endpoints (`/api/auth`)

#### POST `/api/auth/register`
- **Description**: Register new user with blockchain integration
- **Blockchain Integration**: Automatically registers user on UserRegistry contract
- **Request Body**:
```json
{
  "name": "John Doe",
  "email": "john@example.com",
  "password": "securePassword",
  "role": "inspector",
  "walletAddress": "0x...", // Optional
  "zone": "Western",
  "division": "Mumbai",
  "station": "CST"
}
```
- **Response**:
```json
{
  "success": true,
  "message": "User registered successfully",
  "data": {
    "token": "jwt_token",
    "user": {
      "id": "user_id",
      "name": "John Doe",
      "email": "john@example.com",
      "role": "inspector",
      "blockchainVerified": true
    },
    "blockchain": {
      "transactionHash": "0x...",
      "userId": "blockchain_user_id"
    }
  }
}
```

#### POST `/api/auth/verify-blockchain`
- **Description**: Manually verify user on blockchain (if initial registration failed)
- **Headers**: `Authorization: Bearer <token>`

### Asset Management Endpoints (`/api/assets`)

#### POST `/api/assets`
- **Description**: Create new asset with blockchain storage
- **Blockchain Integration**: Stores asset data on AssetRegistry contract
- **Request Body**:
```json
{
  "name": "Track Section A-1",
  "assetType": "track",
  "location": "Mumbai Central - CST",
  "description": "Main line track section",
  "status": "operational",
  "specifications": {
    "length": "2.5km",
    "gauge": "broad"
  }
}
```

#### GET `/api/assets/:id`
- **Description**: Get asset with blockchain verification
- **Response includes blockchain verification status**

#### PUT `/api/assets/:id/status`
- **Description**: Update asset status with blockchain logging
- **Blockchain Integration**: Records status change on blockchain for audit trail

#### GET `/api/assets/:id/verify`
- **Description**: Verify asset data integrity against blockchain

### Inspection Management Endpoints (`/api/inspections`)

#### POST `/api/inspections`
- **Description**: Create inspection record on blockchain
- **Blockchain Integration**: Stores inspection data on InspectionRecords contract
- **Request Body**:
```json
{
  "assetId": "asset_uuid",
  "inspectorId": "user_id",
  "status": "good",
  "notes": "Regular inspection completed",
  "location": "Track marker 15.2km",
  "images": ["image_url_1", "image_url_2"]
}
```

#### GET `/api/inspections/asset/:assetId`
- **Description**: Get all inspections for an asset from blockchain

#### GET `/api/inspections/:id/verify`
- **Description**: Verify inspection data integrity

### User Management Endpoints (`/api/users`)

#### GET `/api/users` (Admin only)
- **Description**: Get all users with blockchain verification status

#### GET `/api/users/:id/blockchain-status`
- **Description**: Check user's blockchain verification status
- **Response**:
```json
{
  "success": true,
  "data": {
    "blockchainVerified": true,
    "blockchainHash": "0x...",
    "walletAddress": "0x...",
    "blockchainStatus": {
      "verified": true,
      "onChainData": { ... }
    }
  }
}
```

## 🔧 Configuration

### Environment Variables
```env
# MongoDB
MONGO_URI=mongodb://localhost:27017/railtrack

# JWT
JWT_SECRET=your_jwt_secret

# Blockchain (Hardhat Local Network)
BLOCKCHAIN_RPC_URL=http://localhost:8545
BLOCKCHAIN_PRIVATE_KEY=your_private_key
BLOCKCHAIN_CHAIN_ID=31337

# Contract Addresses (Auto-loaded from deployment files)
ASSET_REGISTRY_ADDRESS=auto
USER_REGISTRY_ADDRESS=auto
INSPECTION_RECORDS_ADDRESS=auto
```

### Smart Contract Deployment Files
The system automatically loads contract addresses and ABIs from:
- `../contracts/deployments/localhost/AssetRegistry.json`
- `../contracts/deployments/localhost/UserRegistry.json`
- `../contracts/deployments/localhost/InspectionRecords.json`

## 🚀 Getting Started

### Prerequisites
1. **Hardhat Local Network**: Smart contracts deployed locally
2. **MongoDB**: Running database instance
3. **Node.js**: ES modules support

### Installation Steps

1. **Install Dependencies**:
```bash
cd backend
npm install ethers@^6.15.0
```

2. **Start Hardhat Network** (in contracts directory):
```bash
npx hardhat node
```

3. **Deploy Smart Contracts** (in contracts directory):
```bash
npx hardhat run scripts/deploy.js --network localhost
```

4. **Start Backend Server**:
```bash
cd backend
npm start
```

### Verification
- **Blockchain Status**: GET `/api/blockchain/status`
- **Health Check**: GET `/`

## 🛡️ Security Features

### Data Integrity
- **Hash Verification**: All critical data is hashed and stored on blockchain
- **Immutable Audit Trail**: Blockchain provides tamper-proof history
- **Dual Verification**: Cross-checking between MongoDB and blockchain data

### Access Control
- **Role-Based Permissions**: Admin, Inspector, Viewer roles
- **JWT Authentication**: Secure token-based authentication
- **Blockchain Identity**: Optional wallet-based identity verification

### Error Handling
- **Graceful Degradation**: System continues to work even if blockchain is temporarily unavailable
- **Transaction Confirmation**: Waits for transaction confirmation before proceeding
- **Comprehensive Logging**: Detailed logs for debugging and monitoring

## 📝 Smart Contract Integration Points

### Asset Lifecycle
1. **Creation**: `createAsset()` - Stores asset metadata on blockchain
2. **Status Updates**: `updateAssetStatus()` - Records status changes for audit
3. **Verification**: `verifyAssetData()` - Confirms data integrity

### User Management
1. **Registration**: `registerUser()` - Stores user profile and role on blockchain
2. **Role Verification**: `verifyUserRole()` - Confirms user permissions
3. **Profile Updates**: Synchronized between MongoDB and blockchain

### Inspection Workflow
1. **Record Creation**: `createInspection()` - Immutable inspection records
2. **Asset History**: `getInspectionsByAsset()` - Complete inspection timeline
3. **Inspector Tracking**: `getInspectionsByInspector()` - Inspector activity logs

## 🔍 Monitoring and Debugging

### Blockchain Service Status
```javascript
// Check blockchain connection
const status = await blockchainService.getStatus();
console.log('Blockchain Status:', status);
```

### Transaction Monitoring
- All blockchain operations return transaction hashes
- Monitor transactions on blockchain explorer
- Automatic retry mechanism for failed transactions

### Error Handling Patterns
```javascript
try {
  // Blockchain operation
  const result = await blockchainService.createAsset(assetData);
} catch (blockchainError) {
  console.warn('Blockchain operation failed:', blockchainError.message);
  // Continue with MongoDB-only operation
  // Schedule retry for blockchain sync
}
```

## 🎯 Frontend Integration Notes

### API Compatibility
- **Backward Compatible**: All existing frontend endpoints remain functional
- **Enhanced Responses**: Additional blockchain verification data in responses
- **Optional Features**: Blockchain features are additive, not breaking

### Error Handling
- **Graceful Degradation**: Frontend can handle blockchain unavailability
- **Progress Indicators**: Show blockchain verification status to users
- **Retry Mechanisms**: Allow users to retry blockchain operations

### Data Flow
1. **User Action**: Frontend sends request to backend
2. **Dual Storage**: Backend stores in MongoDB + Blockchain
3. **Response**: Backend returns success with blockchain confirmation
4. **Verification**: Frontend can verify data integrity via verification endpoints

This integration provides a robust, secure, and scalable foundation for the Track Management System with blockchain-powered data integrity and audit trails.