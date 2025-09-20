/**
 * Deployment script for Track Management System Smart Contracts
 * 
 * This script deploys all contracts in the correct order:
 * 1. AccessControl (base dependency)
 * 2. AuditLogger (depends on AccessControl)
 * 3. AssetRegistry (depends on AccessControl)
 * 4. InspectionRecords (depends on AccessControl and AssetRegistry)
 * 5. UserRegistry (depends on AccessControl and AuditLogger)
 * 6. TrackManagementSystem (orchestrator - depends on all others)
 * 
 * Usage:
 * npx hardhat run scripts/deploy.js --network localhost
 * npx hardhat run scripts/deploy.js --network hardhat
 */

const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
    console.log("\n🚀 Starting Track Management System Deployment...\n");

    // Get the deployer account
    const [deployer] = await hre.ethers.getSigners();
    console.log("📋 Deployment Details:");
    console.log("   Network:", hre.network.name);
    console.log("   Deployer address:", deployer.address);
    console.log("   Deployer balance:", hre.ethers.formatEther(await deployer.provider.getBalance(deployer.address)), "ETH");
    console.log("");

    // Track deployment addresses and gas costs
    const deploymentInfo = {
        network: hre.network.name,
        deployer: deployer.address,
        timestamp: new Date().toISOString(),
        contracts: {},
        totalGasUsed: 0n,
        totalCostEth: "0"
    };

    try {
        // 1. Deploy AccessControl
        console.log("📝 Deploying AccessControl...");
        const AccessControl = await hre.ethers.getContractFactory("AccessControl");
        const accessControl = await AccessControl.deploy();
        await accessControl.waitForDeployment();
        
        const accessControlAddress = await accessControl.getAddress();
        const accessControlTx = accessControl.deploymentTransaction();
        const accessControlReceipt = await accessControlTx.wait();
        
        deploymentInfo.contracts.AccessControl = {
            address: accessControlAddress,
            gasUsed: accessControlReceipt.gasUsed.toString(),
            transactionHash: accessControlReceipt.hash
        };
        deploymentInfo.totalGasUsed += accessControlReceipt.gasUsed;
        
        console.log("   ✅ AccessControl deployed to:", accessControlAddress);
        console.log("   ⛽ Gas used:", accessControlReceipt.gasUsed.toString());

        // 2. Deploy AuditLogger
        console.log("\n📝 Deploying AuditLogger...");
        const AuditLogger = await hre.ethers.getContractFactory("AuditLogger");
        const auditLogger = await AuditLogger.deploy(accessControlAddress);
        await auditLogger.waitForDeployment();
        
        const auditLoggerAddress = await auditLogger.getAddress();
        const auditLoggerTx = auditLogger.deploymentTransaction();
        const auditLoggerReceipt = await auditLoggerTx.wait();
        
        deploymentInfo.contracts.AuditLogger = {
            address: auditLoggerAddress,
            gasUsed: auditLoggerReceipt.gasUsed.toString(),
            transactionHash: auditLoggerReceipt.hash
        };
        deploymentInfo.totalGasUsed += auditLoggerReceipt.gasUsed;
        
        console.log("   ✅ AuditLogger deployed to:", auditLoggerAddress);
        console.log("   ⛽ Gas used:", auditLoggerReceipt.gasUsed.toString());

        // 3. Deploy AssetRegistry
        console.log("\n📝 Deploying AssetRegistry...");
        const AssetRegistry = await hre.ethers.getContractFactory("AssetRegistry");
        const assetRegistry = await AssetRegistry.deploy(accessControlAddress);
        await assetRegistry.waitForDeployment();
        
        const assetRegistryAddress = await assetRegistry.getAddress();
        const assetRegistryTx = assetRegistry.deploymentTransaction();
        const assetRegistryReceipt = await assetRegistryTx.wait();
        
        deploymentInfo.contracts.AssetRegistry = {
            address: assetRegistryAddress,
            gasUsed: assetRegistryReceipt.gasUsed.toString(),
            transactionHash: assetRegistryReceipt.hash
        };
        deploymentInfo.totalGasUsed += assetRegistryReceipt.gasUsed;
        
        console.log("   ✅ AssetRegistry deployed to:", assetRegistryAddress);
        console.log("   ⛽ Gas used:", assetRegistryReceipt.gasUsed.toString());

        // 4. Deploy InspectionRecords
        console.log("\n📝 Deploying InspectionRecords...");
        const InspectionRecords = await hre.ethers.getContractFactory("InspectionRecords");
        const inspectionRecords = await InspectionRecords.deploy(accessControlAddress, assetRegistryAddress);
        await inspectionRecords.waitForDeployment();
        
        const inspectionRecordsAddress = await inspectionRecords.getAddress();
        const inspectionRecordsTx = inspectionRecords.deploymentTransaction();
        const inspectionRecordsReceipt = await inspectionRecordsTx.wait();
        
        deploymentInfo.contracts.InspectionRecords = {
            address: inspectionRecordsAddress,
            gasUsed: inspectionRecordsReceipt.gasUsed.toString(),
            transactionHash: inspectionRecordsReceipt.hash
        };
        deploymentInfo.totalGasUsed += inspectionRecordsReceipt.gasUsed;
        
        console.log("   ✅ InspectionRecords deployed to:", inspectionRecordsAddress);
        console.log("   ⛽ Gas used:", inspectionRecordsReceipt.gasUsed.toString());

        // 5. Deploy UserRegistry
        console.log("\n📝 Deploying UserRegistry...");
        const UserRegistry = await hre.ethers.getContractFactory("UserRegistry");
        const userRegistry = await UserRegistry.deploy(accessControlAddress, auditLoggerAddress);
        await userRegistry.waitForDeployment();
        
        const userRegistryAddress = await userRegistry.getAddress();
        const userRegistryTx = userRegistry.deploymentTransaction();
        const userRegistryReceipt = await userRegistryTx.wait();
        
        deploymentInfo.contracts.UserRegistry = {
            address: userRegistryAddress,
            gasUsed: userRegistryReceipt.gasUsed.toString(),
            transactionHash: userRegistryReceipt.hash
        };
        deploymentInfo.totalGasUsed += userRegistryReceipt.gasUsed;
        
        console.log("   ✅ UserRegistry deployed to:", userRegistryAddress);
        console.log("   ⛽ Gas used:", userRegistryReceipt.gasUsed.toString());

        // 6. Deploy TrackManagementSystem (Main Orchestrator)
        console.log("\n📝 Deploying TrackManagementSystem...");
        const TrackManagementSystem = await hre.ethers.getContractFactory("TrackManagementSystem");
        const trackManagementSystem = await TrackManagementSystem.deploy(
            "Indian Railway Track Management System",
            "v1.0.0"
        );
        await trackManagementSystem.waitForDeployment();
        
        const trackManagementSystemAddress = await trackManagementSystem.getAddress();
        const trackManagementSystemTx = trackManagementSystem.deploymentTransaction();
        const trackManagementSystemReceipt = await trackManagementSystemTx.wait();
        
        deploymentInfo.contracts.TrackManagementSystem = {
            address: trackManagementSystemAddress,
            gasUsed: trackManagementSystemReceipt.gasUsed.toString(),
            transactionHash: trackManagementSystemReceipt.hash
        };
        deploymentInfo.totalGasUsed += trackManagementSystemReceipt.gasUsed;
        
        console.log("   ✅ TrackManagementSystem deployed to:", trackManagementSystemAddress);
        console.log("   ⛽ Gas used:", trackManagementSystemReceipt.gasUsed.toString());

        // Calculate total deployment cost
        const gasPrice = await deployer.provider.getFeeData();
        const totalCostWei = deploymentInfo.totalGasUsed * (gasPrice.gasPrice || 20000000000n);
        deploymentInfo.totalCostEth = hre.ethers.formatEther(totalCostWei);

        // Display deployment summary
        console.log("\n🎉 Deployment Completed Successfully!");
        console.log("=====================================");
        console.log("📊 Deployment Summary:");
        console.log("   Total Gas Used:", deploymentInfo.totalGasUsed.toString());
        console.log("   Total Cost:", deploymentInfo.totalCostEth, "ETH");
        console.log("");
        console.log("📋 Contract Addresses:");
        Object.entries(deploymentInfo.contracts).forEach(([name, info]) => {
            console.log(`   ${name}: ${info.address}`);
        });

        // Save deployment information
        const deploymentsDir = path.join(__dirname, "..", "deployments");
        if (!fs.existsSync(deploymentsDir)) {
            fs.mkdirSync(deploymentsDir, { recursive: true });
        }

        const deploymentFile = path.join(deploymentsDir, `${hre.network.name}-${Date.now()}.json`);
        fs.writeFileSync(deploymentFile, JSON.stringify(deploymentInfo, (key, value) =>
            typeof value === 'bigint' ? value.toString() : value, 2));
        console.log("\n💾 Deployment info saved to:", deploymentFile);

        // Save ABIs for backend integration
        const abisDir = path.join(__dirname, "..", "abis");
        if (!fs.existsSync(abisDir)) {
            fs.mkdirSync(abisDir, { recursive: true });
        }

        // Save contract ABIs
        const contractNames = [
            "AccessControl",
            "AssetRegistry", 
            "InspectionRecords",
            "AuditLogger",
            "UserRegistry",
            "TrackManagementSystem"
        ];

        console.log("\n📄 Saving ABIs for backend integration...");
        for (const contractName of contractNames) {
            const artifactPath = path.join(__dirname, "..", "artifacts", "contracts", `${contractName}.sol`, `${contractName}.json`);
            if (fs.existsSync(artifactPath)) {
                const artifact = JSON.parse(fs.readFileSync(artifactPath, "utf8"));
                const abiPath = path.join(abisDir, `${contractName}.json`);
                fs.writeFileSync(abiPath, JSON.stringify(artifact.abi, null, 2));
                console.log(`   ✅ ${contractName} ABI saved to abis/${contractName}.json`);
            }
        }

        // Create backend integration file
        const backendIntegration = {
            networkName: hre.network.name,
            chainId: hre.network.config.chainId,
            contracts: deploymentInfo.contracts,
            rpcUrl: hre.network.name === "localhost" ? "http://127.0.0.1:8545" : "hardhat_internal",
            deploymentDate: deploymentInfo.timestamp
        };

        const backendFile = path.join(deploymentsDir, `backend-integration-${hre.network.name}.json`);
        fs.writeFileSync(backendFile, JSON.stringify(backendIntegration, null, 2));
        console.log(`   ✅ Backend integration file saved to: ${backendFile}`);

        console.log("\n🔧 Next Steps:");
        console.log("1. Copy the contract addresses to your backend environment variables");
        console.log("2. Use the ABI files in the 'abis/' folder for your backend integration");
        console.log("3. Run 'npx hardhat test' to verify the deployment");
        console.log("4. Start your backend and test the integration");

        return deploymentInfo;

    } catch (error) {
        console.error("\n❌ Deployment failed:", error);
        throw error;
    }
}

// Execute deployment
if (require.main === module) {
    main()
        .then(() => process.exit(0))
        .catch((error) => {
            console.error(error);
            process.exit(1);
        });
}

module.exports = main;