/**
 * Demo script showing how to interact with deployed contracts
 * 
 * This script demonstrates typical usage patterns for the
 * Track Management System contracts including:
 * - User registration
 * - Asset creation
 * - Inspection recording
 * - Audit logging
 * 
 * Usage:
 * npx hardhat run scripts/demo.js --network localhost
 */

const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
    console.log("\n🎭 Track Management System Demo\n");

    // Load deployment info
    const deploymentsDir = path.join(__dirname, "..", "deployments");
    const backendFile = path.join(deploymentsDir, `backend-integration-${hre.network.name}.json`);
    
    if (!fs.existsSync(backendFile)) {
        console.error("❌ Please run deployment first: npx hardhat run scripts/deploy.js --network localhost");
        return;
    }

    const deploymentInfo = JSON.parse(fs.readFileSync(backendFile, "utf8"));
    
    // Get signers
    const [deployer, inspector, stationSupervisor, zoneAdmin] = await hre.ethers.getSigners();
    
    console.log("👥 Demo Participants:");
    console.log(`   Deployer (Super Admin): ${deployer.address}`);
    console.log(`   Inspector: ${inspector.address}`);
    console.log(`   Station Supervisor: ${stationSupervisor.address}`);
    console.log(`   Zone Admin: ${zoneAdmin.address}\n`);

    // Get contract instances
    const trackManagementSystem = await hre.ethers.getContractAt(
        "TrackManagementSystem", 
        deploymentInfo.contracts.TrackManagementSystem.address
    );
    
    const accessControl = await hre.ethers.getContractAt(
        "AccessControl", 
        deploymentInfo.contracts.AccessControl.address
    );
    
    const assetRegistry = await hre.ethers.getContractAt(
        "AssetRegistry", 
        deploymentInfo.contracts.AssetRegistry.address
    );
    
    const inspectionRecords = await hre.ethers.getContractAt(
        "InspectionRecords", 
        deploymentInfo.contracts.InspectionRecords.address
    );

    try {
        console.log("🔧 Starting Demo Workflow...\n");

        // Step 1: Register users
        console.log("1️⃣ Registering Users...");
        
        // Register inspector
        await trackManagementSystem.registerUser(
            inspector.address,
            "inspector@railway.gov.in",
            5, // INSPECTOR
            "EMP001",
            "Senior Track Inspector",
            "Track Maintenance",
            "+91-9876543210",
            1, // zoneId
            1, // divisionId
            1  // stationId
        );
        console.log("   ✅ Inspector registered");

        // Register station supervisor
        await accessControl.registerUser(
            stationSupervisor.address,
            "supervisor@railway.gov.in",
            4, // STATION_SUPERVISOR
            1, 1, 1, 0
        );
        console.log("   ✅ Station Supervisor registered");

        // Register zone admin
        await accessControl.registerUser(
            zoneAdmin.address,
            "admin@railway.gov.in",
            2, // ZONE_ADMIN
            1, 0, 0, 0
        );
        console.log("   ✅ Zone Admin registered");

        // Step 2: Create assets
        console.log("\n2️⃣ Creating Assets...");
        
        const assets = [
            {
                qrCode: "RAIL_TRACK_001",
                name: "Main Line Track Section A1",
                category: "Track Infrastructure",
                location: "Station A - Platform 1",
                manufacturer: "Indian Railway Construction Company",
                batchNumber: "IRCC2024001"
            },
            {
                qrCode: "RAIL_SIGNAL_002",
                name: "Automatic Block Signaling System",
                category: "Signaling Equipment",
                location: "KM 45.2 - Signal Post",
                manufacturer: "Railway Signal Industries",
                batchNumber: "RSI2024002"
            },
            {
                qrCode: "RAIL_BRIDGE_003",
                name: "Steel Girder Bridge",
                category: "Bridge Infrastructure",
                location: "KM 67.8 - River Crossing",
                manufacturer: "Steel Bridge Corporation",
                batchNumber: "SBC2024003"
            }
        ];

        for (const asset of assets) {
            await trackManagementSystem.connect(deployer).createAssetComplete(
                asset.qrCode,
                asset.name,
                asset.category,
                asset.location,
                asset.manufacturer,
                asset.batchNumber,
                25, // expectedLifeYears
                5   // warrantyYears
            );
            console.log(`   ✅ Created asset: ${asset.name}`);
        }

        // Step 3: Record inspections
        console.log("\n3️⃣ Recording Inspections...");
        
        const inspections = [
            {
                qrCode: "RAIL_TRACK_001",
                condition: 0, // GOOD
                remarks: "Track in excellent condition, no visible wear"
            },
            {
                qrCode: "RAIL_SIGNAL_002",
                condition: 1, // NEEDS_REPAIR
                remarks: "Signal lamp needs replacement, minor wiring issue"
            },
            {
                qrCode: "RAIL_BRIDGE_003",
                condition: 2, // FAULTY
                remarks: "Critical structural crack detected in main beam"
            }
        ];

        for (const inspection of inspections) {
            const tx = await trackManagementSystem.connect(inspector).performInspectionComplete(
                inspection.qrCode,
                inspection.condition,
                inspection.remarks,
                "Field Inspection Location"
            );
            
            const receipt = await tx.wait();
            console.log(`   ✅ Inspection recorded for ${inspection.qrCode}`);
        }

        // Step 4: Display system status
        console.log("\n4️⃣ System Status Summary...");
        
        const systemStatus = await trackManagementSystem.getSystemStatus();
        console.log(`   📊 Total Users: ${systemStatus.totalUsers}`);
        console.log(`   📦 Total Assets: ${systemStatus.totalAssets}`);
        console.log(`   🔍 Total Inspections: ${systemStatus.totalInspections}`);
        console.log(`   📝 Total Audit Logs: ${systemStatus.totalAuditLogs}`);
        console.log(`   ✅ System Active: ${systemStatus.isSystemActive}`);

        // Step 5: Demonstrate asset lifecycle
        console.log("\n5️⃣ Asset Lifecycle Demo...");
        
        // Get complete asset info
        const assetInfo = await trackManagementSystem.getCompleteAssetInfo("RAIL_TRACK_001");
        console.log(`   Asset: ${assetInfo.asset.name}`);
        console.log(`   Status: ${assetInfo.asset.status}`);
        console.log(`   Inspections: ${assetInfo.inspectionIds.length}`);
        console.log(`   Last Inspection: ${assetInfo.latestInspection.condition}`);

        // Step 6: Demonstrate user profile
        console.log("\n6️⃣ User Profile Demo...");
        
        const userInfo = await trackManagementSystem.getCompleteUserInfo(inspector.address);
        console.log(`   User Email: ${userInfo.user.email}`);
        console.log(`   Role: ${userInfo.user.role}`);
        console.log(`   Active: ${userInfo.user.isActive}`);

        console.log("\n🎉 Demo Completed Successfully!");
        console.log("=====================================");
        console.log("✅ User registration and management");
        console.log("✅ Asset creation and tracking");
        console.log("✅ Inspection recording and verification");
        console.log("✅ Audit logging and transparency");
        console.log("✅ System integration and orchestration");
        
        console.log("\n🚀 The Track Management System is fully functional!");
        console.log("📋 Ready for backend integration with your Node.js application");

    } catch (error) {
        console.error("\n❌ Demo failed:", error.message);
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