# Hardhat Framework Setup Guide

This guide provides complete instructions for compiling, testing, and deploying the Track Management System smart contracts using Hardhat.

## 📋 Prerequisites

Before starting, ensure you have:
- Node.js (v16 or higher)
- npm or yarn package manager
- Git (for version control)

## 🚀 Quick Setup

### 1. Install Dependencies

Navigate to the contracts folder and install all required packages:

```bash
cd contracts
npm install
```

This will install:
- Hardhat (development framework)
- Ethers.js (blockchain interaction library)
- Chai (testing framework)
- TypeScript support
- OpenZeppelin contracts (if needed)
- Gas reporter and coverage tools

### 2. Verify Installation

Check if Hardhat is properly installed:

```bash
npx hardhat --version
```

You should see output similar to:
```
2.19.0
```

## 🛠️ Development Commands

### Compilation

Compile all smart contracts:

```bash
# Compile contracts
npx hardhat compile

# Clean and recompile
npx hardhat clean
npx hardhat compile
```

**What this does:**
- Compiles all `.sol` files in the `contracts/` folder
- Generates bytecode and ABI files in `artifacts/`
- Creates TypeScript definitions in `typechain-types/`
- Checks for compilation errors and warnings

**Expected Output:**
```
Compiling 6 files with 0.8.19
Compilation finished successfully
```

### Testing

Run the comprehensive test suite:

```bash
# Run all tests
npx hardhat test

# Run tests with gas reporting
REPORT_GAS=true npx hardhat test

# Run specific test file
npx hardhat test test/TrackManagementSystem.test.js

# Run tests with coverage report
npx hardhat coverage
```

**What this does:**
- Executes all tests in the `test/` folder
- Deploys contracts to a temporary Hardhat network
- Validates contract functionality and security
- Reports gas usage for optimization

**Expected Output:**
```
Track Management System
✓ Should deploy with correct initial state
✓ Should register new users correctly
✓ Should create assets correctly
✓ Should record inspections correctly
✓ Should complete full asset lifecycle

6 passing (2.3s)
```

### Local Deployment

Deploy contracts to local Hardhat network:

```bash
# Start local Hardhat node (in separate terminal)
npx hardhat node

# Deploy to local network (in another terminal)
npx hardhat run scripts/deploy.js --network localhost

# Alternative: Deploy to in-memory network
npx hardhat run scripts/deploy.js --network hardhat
```

**What this does:**
- Deploys all contracts in correct dependency order
- Saves deployment addresses and ABIs
- Creates backend integration files
- Verifies deployment success

**Expected Output:**
```
🚀 Starting Track Management System Deployment...

📋 Deployment Details:
   Network: localhost
   Deployer address: 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266
   Deployer balance: 10000.0 ETH

📝 Deploying AccessControl...
   ✅ AccessControl deployed to: 0x5FbDB2315678afecb367f032d93F642f64180aa3
   ⛽ Gas used: 2,345,678

[... additional deployments ...]

🎉 Deployment Completed Successfully!
```

## 📁 Project Structure

After setup, your folder structure should look like:

```
contracts/
├── contracts/              # Smart contract source files
│   ├── AccessControl.sol
│   ├── AssetRegistry.sol
│   ├── InspectionRecords.sol
│   ├── AuditLogger.sol
│   ├── UserRegistry.sol
│   └── TrackManagementSystem.sol
├── scripts/                # Deployment and utility scripts
│   ├── deploy.js
│   ├── verify-deployment.js
│   └── demo.js
├── test/                   # Test files
│   └── TrackManagementSystem.test.js
├── artifacts/              # Compiled contract artifacts (auto-generated)
├── cache/                  # Hardhat cache (auto-generated)
├── typechain-types/        # TypeScript definitions (auto-generated)
├── deployments/            # Deployment records (auto-generated)
├── abis/                   # ABI files for backend (auto-generated)
├── hardhat.config.js       # Hardhat configuration
├── package.json            # Node.js dependencies
└── .env                    # Environment variables
```

## 🔧 Configuration Details

### hardhat.config.js

The configuration file includes:

```javascript
module.exports = {
  solidity: {
    version: "0.8.19",
    settings: {
      optimizer: { enabled: true, runs: 200 }
    }
  },
  networks: {
    hardhat: { /* in-memory network */ },
    localhost: { 
      url: "http://127.0.0.1:8545",
      chainId: 31337 
    }
  },
  gasReporter: { enabled: true },
  // ... additional settings
};
```

### Environment Variables (.env)

```bash
# Development settings
NODE_ENV=development
REPORT_GAS=false

# Deployment addresses (populated after deployment)
ACCESS_CONTROL_ADDRESS=
ASSET_REGISTRY_ADDRESS=
# ... other addresses
```

## 📋 Step-by-Step Deployment Process

### 1. Start Local Blockchain

Open a terminal and start the Hardhat node:

```bash
cd contracts
npx hardhat node
```

**Expected Output:**
```
Started HTTP and WebSocket JSON-RPC server at http://127.0.0.1:8545/

Accounts
========
Account #0: 0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266 (10000 ETH)
Account #1: 0x70997970C51812dc3A010C7d01b50e0d17dc79C8 (10000 ETH)
...
```

**Keep this terminal running** - it's your local blockchain.

### 2. Deploy Contracts

In a new terminal, deploy the contracts:

```bash
cd contracts
npx hardhat run scripts/deploy.js --network localhost
```

The deployment script will:
1. Deploy AccessControl first (base dependency)
2. Deploy AuditLogger (requires AccessControl)
3. Deploy AssetRegistry (requires AccessControl)
4. Deploy InspectionRecords (requires AccessControl + AssetRegistry)
5. Deploy UserRegistry (requires AccessControl + AuditLogger)
6. Deploy TrackManagementSystem (orchestrator)

### 3. Verify Deployment

Verify everything deployed correctly:

```bash
npx hardhat run scripts/verify-deployment.js --network localhost
```

### 4. Run Demo

See the contracts in action:

```bash
npx hardhat run scripts/demo.js --network localhost
```

## 🧪 Testing Guide

### Running Tests

```bash
# Basic test run
npx hardhat test

# Detailed output
npx hardhat test --verbose

# Gas usage analysis
REPORT_GAS=true npx hardhat test
```

### Test Coverage

```bash
# Generate coverage report
npx hardhat coverage
```

This creates an HTML coverage report in `coverage/index.html`.

### Test Structure

The main test file covers:
- ✅ AccessControl functionality
- ✅ Asset registration and management
- ✅ Inspection recording and verification
- ✅ Integration between contracts
- ✅ Security and permission checks
- ✅ Complete workflow testing

## 🔗 Backend Integration

After successful deployment, you'll find:

### ABI Files
Location: `abis/`
- `AccessControl.json`
- `AssetRegistry.json`
- `InspectionRecords.json`
- `AuditLogger.json`
- `UserRegistry.json`
- `TrackManagementSystem.json`

### Deployment Info
Location: `deployments/backend-integration-localhost.json`

```json
{
  "networkName": "localhost",
  "chainId": 31337,
  "contracts": {
    "AccessControl": { "address": "0x..." },
    "AssetRegistry": { "address": "0x..." },
    // ... other contracts
  },
  "rpcUrl": "http://127.0.0.1:8545"
}
```

### Integration Example

Use this information in your Node.js backend:

```javascript
const { ethers } = require('ethers');
const deploymentInfo = require('./contracts/deployments/backend-integration-localhost.json');
const TrackManagementSystemABI = require('./contracts/abis/TrackManagementSystem.json');

// Connect to local network
const provider = new ethers.JsonRpcProvider('http://127.0.0.1:8545');
const contract = new ethers.Contract(
  deploymentInfo.contracts.TrackManagementSystem.address,
  TrackManagementSystemABI,
  provider
);

// Example: Get system status
const status = await contract.getSystemStatus();
console.log('Total Assets:', status.totalAssets.toString());
```

## 🛠️ Common Commands Reference

```bash
# Development
npx hardhat compile          # Compile contracts
npx hardhat clean           # Clean artifacts
npx hardhat test            # Run tests
npx hardhat coverage        # Test coverage

# Local Deployment
npx hardhat node            # Start local blockchain
npx hardhat run scripts/deploy.js --network localhost

# Verification
npx hardhat run scripts/verify-deployment.js --network localhost
npx hardhat run scripts/demo.js --network localhost

# Gas Analysis
REPORT_GAS=true npx hardhat test

# Console (for debugging)
npx hardhat console --network localhost
```

## 🔍 Troubleshooting

### Common Issues

1. **"Cannot find module" errors**
   ```bash
   # Solution: Install dependencies
   npm install
   ```

2. **"Contract not deployed" errors**
   ```bash
   # Solution: Deploy first
   npx hardhat run scripts/deploy.js --network localhost
   ```

3. **"Network connection failed"**
   ```bash
   # Solution: Start Hardhat node first
   npx hardhat node
   ```

4. **Gas estimation errors**
   ```bash
   # Solution: Check account balances and gas limits
   ```

### Getting Help

- Check Hardhat documentation: https://hardhat.org/docs
- Review error logs in the terminal
- Verify network connectivity
- Ensure proper account funding

## 🚀 Next Steps

1. **Local Testing**: Complete all local testing
2. **Backend Integration**: Connect with your Node.js application
3. **Testnet Deployment**: Deploy to Sepolia or Mumbai testnet
4. **Production Deployment**: Deploy to mainnet (Ethereum/Polygon)

## ⚡ Performance Tips

- Use `--network hardhat` for faster testing (in-memory)
- Enable gas reporter only when needed
- Use specific test files during development
- Clean artifacts if compilation issues occur

This completes your Hardhat framework setup! Your smart contracts are now ready for development, testing, and integration with your Track Management System backend.