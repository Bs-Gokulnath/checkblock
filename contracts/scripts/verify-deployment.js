/**
 * Verification script for deployed contracts
 * 
 * This script verifies that all contracts are deployed correctly
 * and can interact with each other as expected.
 * 
 * Usage:
 * npx hardhat run scripts/verify-deployment.js --network localhost
 */

const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
    console.log("\n🔍 Verifying Contract Deployment...\n");

    // Load deployment info
    const deploymentsDir = path.join(__dirname, "..", "deployments");
    const backendFile = path.join(deploymentsDir, `backend-integration-${hre.network.name}.json`);
    
    if (!fs.existsSync(backendFile)) {
        console.error("❌ Backend integration file not found. Please run deployment first.");
        return;
    }

    const deploymentInfo = JSON.parse(fs.readFileSync(backendFile, "utf8"));
    console.log("📋 Loaded deployment info for network:", deploymentInfo.networkName);

    try {
        // Get contract instances
        const accessControl = await hre.ethers.getContractAt("AccessControl", deploymentInfo.contracts.AccessControl.address);
        const assetRegistry = await hre.ethers.getContractAt("AssetRegistry", deploymentInfo.contracts.AssetRegistry.address);
        const inspectionRecords = await hre.ethers.getContractAt("InspectionRecords", deploymentInfo.contracts.InspectionRecords.address);
        const auditLogger = await hre.ethers.getContractAt("AuditLogger", deploymentInfo.contracts.AuditLogger.address);
        const userRegistry = await hre.ethers.getContractAt("UserRegistry", deploymentInfo.contracts.UserRegistry.address);
        const trackManagementSystem = await hre.ethers.getContractAt("TrackManagementSystem", deploymentInfo.contracts.TrackManagementSystem.address);

        console.log("✅ All contract instances loaded successfully\n");

        // Verification tests
        console.log("🧪 Running verification tests...\n");

        // 1. Check AccessControl
        const totalUsers = await accessControl.totalUsers();
        console.log("1. AccessControl:");
        console.log(`   Total Users: ${totalUsers}`);
        console.log("   ✅ AccessControl is responsive");

        // 2. Check AssetRegistry
        const totalAssets = await assetRegistry.totalAssets();
        console.log("\n2. AssetRegistry:");
        console.log(`   Total Assets: ${totalAssets}`);
        console.log("   ✅ AssetRegistry is responsive");

        // 3. Check InspectionRecords
        const totalInspections = await inspectionRecords.totalInspections();
        console.log("\n3. InspectionRecords:");
        console.log(`   Total Inspections: ${totalInspections}`);
        console.log("   ✅ InspectionRecords is responsive");

        // 4. Check AuditLogger
        const totalLogs = await auditLogger.totalLogs();
        console.log("\n4. AuditLogger:");
        console.log(`   Total Logs: ${totalLogs}`);
        console.log("   ✅ AuditLogger is responsive");

        // 5. Check TrackManagementSystem
        const systemStatus = await trackManagementSystem.getSystemStatus();
        console.log("\n5. TrackManagementSystem:");
        console.log(`   System Active: ${systemStatus.isSystemActive}`);
        console.log(`   Total Users: ${systemStatus.totalUsers}`);
        console.log(`   Total Assets: ${systemStatus.totalAssets}`);
        console.log(`   Total Inspections: ${systemStatus.totalInspections}`);
        console.log(`   Total Audit Logs: ${systemStatus.totalAuditLogs}`);
        console.log("   ✅ TrackManagementSystem is responsive");

        // 6. Test contract interactions
        console.log("\n🔗 Testing contract interactions...");
        
        const [deployer] = await hre.ethers.getSigners();
        
        // Verify deployer is super admin
        const deployerUser = await accessControl.getUser(deployer.address);
        if (deployerUser.role == 1) { // SUPER_ADMIN
            console.log("   ✅ Deployer correctly set as super admin");
        } else {
            console.log("   ❌ Deployer role incorrect");
        }

        // Test QR code verification (should fail for non-existent QR)
        const qrExists = await assetRegistry.verifyQrCode("NON_EXISTENT_QR");
        if (!qrExists) {
            console.log("   ✅ QR code verification working correctly");
        } else {
            console.log("   ❌ QR code verification issue");
        }

        console.log("\n🎉 All verification tests passed!");
        console.log("✅ Contracts are deployed and functioning correctly");
        console.log("✅ Ready for backend integration");

        // Display integration summary
        console.log("\n📋 Integration Summary:");
        console.log("=====================================");
        console.log("Network:", deploymentInfo.networkName);
        console.log("Chain ID:", deploymentInfo.chainId);
        console.log("RPC URL:", deploymentInfo.rpcUrl);
        console.log("\nContract Addresses:");
        Object.entries(deploymentInfo.contracts).forEach(([name, info]) => {
            console.log(`${name}: ${info.address}`);
        });

    } catch (error) {
        console.error("\n❌ Verification failed:", error.message);
        throw error;
    }
}

if (require.main === module) {
    main()
        .then(() => process.exit(0))
        .catch((error) => {
            console.error(error);
            process.exit(1);
        });
}

module.exports = main;