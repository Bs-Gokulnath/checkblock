import { ethers } from 'ethers';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);

/**
 * Blockchain Service - Handles all smart contract interactions
 * This service provides a layer between the backend and deployed smart contracts
 */
class BlockchainService {
    constructor() {
        this.provider = null;
        this.signer = null;
        this.contracts = {};
        this.contractAddresses = {};
        this.isInitialized = false;
    }

    /**
     * Initialize blockchain connection and load contracts
     */
    async initialize() {
        try {
            // Connect to blockchain network from environment variables
            const rpcUrl = process.env.BLOCKCHAIN_NETWORK || 'http://127.0.0.1:8545';
            this.provider = new ethers.JsonRpcProvider(rpcUrl);
            
            // Use the first account from Hardhat (deployer account)
            // In production, use environment variables for private keys
            const privateKey = process.env.BLOCKCHAIN_PRIVATE_KEY || '0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80';
            this.signer = new ethers.Wallet(privateKey, this.provider);

            // Load contract addresses and ABIs
            await this.loadContracts();

            this.isInitialized = true;
            console.log('✅ Blockchain service initialized successfully');
            console.log(`   Connected to: ${rpcUrl}`);
            console.log(`   Signer address: ${this.signer.address}`);
            
        } catch (error) {
            console.error('❌ Failed to initialize blockchain service:', error.message);
            throw error;
        }
    }

    /**
     * Load contract addresses and ABIs from deployment files
     */
    async loadContracts() {
        try {
            console.log('🔗 Loading smart contracts...');

            // For development, use deployed contract addresses
            // These should be updated after each deployment
            const deployedContracts = {
                AssetRegistry: '0x9fE46736679d2D9a65F0992F2272dE9f3c7fa6e0',
                UserRegistry: '0xCf7Ed3AccA5a467e9e704C703E8D87F634fB0Fc9', 
                InspectionRecords: '0xDc64a140Aa3E981100a9becA4E685f962f0cF6C9'
            };

            // Simple ABI for testing (minimal interface)
            const simpleABI = [
                "function createAsset(string memory name, string memory assetType, string memory location, string memory description, uint8 status) external returns (uint256)",
                "function getAsset(uint256 assetId) external view returns (string memory name, string memory assetType, string memory location, string memory description, uint8 status, uint256 createdAt, address owner)",
                "function updateAssetStatus(uint256 assetId, uint8 newStatus, string memory notes) external",
                "function registerUser(string memory name, string memory email, string memory role, string memory zone, string memory division, string memory station) external returns (uint256)",
                "function getUser(uint256 userId) external view returns (string memory name, string memory email, string memory role, uint256 createdAt, bool isActive)",
                "function createInspection(uint256 assetId, uint256 inspectorId, uint8 status, string memory notes, string memory location) external returns (uint256)",
                "function getInspection(uint256 inspectionId) external view returns (uint256 assetId, uint256 inspectorId, uint8 status, string memory notes, string memory location, uint256 timestamp)"
            ];

            // Create contract instances
            this.contracts.assetRegistry = new ethers.Contract(
                deployedContracts.AssetRegistry,
                simpleABI,
                this.signer
            );

            this.contracts.userRegistry = new ethers.Contract(
                deployedContracts.UserRegistry,
                simpleABI,
                this.signer
            );

            this.contracts.inspectionRecords = new ethers.Contract(
                deployedContracts.InspectionRecords,
                simpleABI,
                this.signer
            );

            console.log('✅ All contracts loaded successfully');
        } catch (error) {
            console.error('❌ Failed to load contracts:', error.message);
            throw error;
        }
    }

    /**
     * Ensure service is initialized before operations
     */
    ensureInitialized() {
        if (!this.isInitialized) {
            throw new Error('Blockchain service not initialized. Call initialize() first.');
        }
    }

    /**
     * Asset Registry Methods
     */

    /**
     * Create an asset on the blockchain
     * @param {Object} assetData - Asset data from backend
     * @returns {Object} Transaction result with blockchain data
     */
    async createAsset(assetData) {
        this.ensureInitialized();
        
        try {
            console.log('🔗 Creating asset on blockchain:', assetData.qrCode);
            
            // Call smart contract createAsset function
            const tx = await this.contracts.assetRegistry.createAsset(
                assetData.qrCode,
                assetData.name,
                assetData.category || assetData.assetType,
                assetData.location,
                assetData.manufacturer
            );

            // Wait for transaction confirmation
            const receipt = await tx.wait();
            
            console.log('✅ Asset created on blockchain');
            console.log(`   Transaction hash: ${receipt.hash}`);
            console.log(`   Gas used: ${receipt.gasUsed.toString()}`);

            // Get the created asset from blockchain to retrieve UUID
            const blockchainAsset = await this.contracts.assetRegistry.getAsset(assetData.qrCode);
            
            return {
                success: true,
                transactionHash: receipt.hash,
                gasUsed: receipt.gasUsed.toString(),
                blockNumber: receipt.blockNumber,
                uuid: blockchainAsset.uuid,
                dataHash: blockchainAsset.dataHash
            };

        } catch (error) {
            console.error('❌ Failed to create asset on blockchain:', error.message);
            throw new Error(`Blockchain asset creation failed: ${error.message}`);
        }
    }

    /**
     * Get asset from blockchain
     * @param {string} qrCode - Asset QR code
     * @returns {Object} Asset data from blockchain
     */
    async getAsset(qrCode) {
        this.ensureInitialized();
        
        try {
            const asset = await this.contracts.assetRegistry.getAsset(qrCode);
            
            return {
                uuid: asset.uuid,
                qrCode: asset.qrCode,
                name: asset.name,
                category: asset.category,
                status: this.getAssetStatusName(asset.status),
                location: asset.location,
                manufacturer: asset.manufacturer,
                installationDate: new Date(Number(asset.installationDate) * 1000),
                currentOwner: asset.currentOwner,
                createdBy: asset.createdBy,
                createdAt: new Date(Number(asset.createdAt) * 1000),
                dataHash: asset.dataHash,
                exists: asset.exists
            };

        } catch (error) {
            console.error('❌ Failed to get asset from blockchain:', error.message);
            throw new Error(`Blockchain asset retrieval failed: ${error.message}`);
        }
    }

    /**
     * Update asset status on blockchain
     * @param {string} qrCode - Asset QR code
     * @param {string} status - New status
     * @param {string} remarks - Update remarks
     * @returns {Object} Transaction result
     */
    async updateAssetStatus(qrCode, status, remarks = '') {
        this.ensureInitialized();
        
        try {
            console.log('🔗 Updating asset status on blockchain:', qrCode, status);
            
            const statusCode = this.getAssetStatusCode(status);
            const tx = await this.contracts.assetRegistry.updateAssetStatus(
                qrCode,
                statusCode,
                remarks
            );

            const receipt = await tx.wait();
            
            console.log('✅ Asset status updated on blockchain');
            console.log(`   Transaction hash: ${receipt.hash}`);

            return {
                success: true,
                transactionHash: receipt.hash,
                gasUsed: receipt.gasUsed.toString(),
                blockNumber: receipt.blockNumber
            };

        } catch (error) {
            console.error('❌ Failed to update asset status on blockchain:', error.message);
            throw new Error(`Blockchain asset status update failed: ${error.message}`);
        }
    }

    /**
     * User Registry Methods
     */

    /**
     * Register user on blockchain
     * @param {Object} userData - User data from backend
     * @returns {Object} Transaction result
     */
    async registerUser(userData) {
        this.ensureInitialized();
        
        try {
            console.log('🔗 Registering user on blockchain:', userData.email);
            
            const tx = await this.contracts.accessControl.registerUser(
                userData.walletAddress || this.signer.address, // Use provided address or default
                userData.email,
                userData.name,
                this.getUserRoleCode(userData.role),
                userData.zone || '',
                userData.division || '',
                userData.station || ''
            );

            const receipt = await tx.wait();
            
            console.log('✅ User registered on blockchain');
            console.log(`   Transaction hash: ${receipt.hash}`);

            return {
                success: true,
                transactionHash: receipt.hash,
                gasUsed: receipt.gasUsed.toString(),
                blockNumber: receipt.blockNumber
            };

        } catch (error) {
            console.error('❌ Failed to register user on blockchain:', error.message);
            throw new Error(`Blockchain user registration failed: ${error.message}`);
        }
    }

    /**
     * Inspection Records Methods
     */

    /**
     * Record inspection on blockchain
     * @param {Object} inspectionData - Inspection data from backend
     * @returns {Object} Transaction result with inspection ID
     */
    async recordInspection(inspectionData) {
        this.ensureInitialized();
        
        try {
            console.log('🔗 Recording inspection on blockchain:', inspectionData.assetQrCode);
            
            const tx = await this.contracts.inspectionRecords.recordInspection(
                inspectionData.assetQrCode,
                this.getConditionCode(inspectionData.condition),
                inspectionData.remarks || '',
                inspectionData.location || '',
                inspectionData.images ? JSON.stringify(inspectionData.images) : ''
            );

            const receipt = await tx.wait();
            
            // Get inspection ID from event logs
            const events = receipt.logs.filter(log => {
                try {
                    const parsed = this.contracts.inspectionRecords.interface.parseLog(log);
                    return parsed.name === 'InspectionRecorded';
                } catch {
                    return false;
                }
            });

            let inspectionId = null;
            if (events.length > 0) {
                const parsed = this.contracts.inspectionRecords.interface.parseLog(events[0]);
                inspectionId = parsed.args.inspectionId.toString();
            }
            
            console.log('✅ Inspection recorded on blockchain');
            console.log(`   Transaction hash: ${receipt.hash}`);
            console.log(`   Inspection ID: ${inspectionId}`);

            return {
                success: true,
                transactionHash: receipt.hash,
                gasUsed: receipt.gasUsed.toString(),
                blockNumber: receipt.blockNumber,
                inspectionId: inspectionId
            };

        } catch (error) {
            console.error('❌ Failed to record inspection on blockchain:', error.message);
            throw new Error(`Blockchain inspection recording failed: ${error.message}`);
        }
    }

    /**
     * Utility Methods
     */

    /**
     * Convert status string to status code
     */
    getAssetStatusCode(status) {
        const statusMap = {
            'available': 0,
            'in_use': 1,
            'maintenance': 2,
            'faulty': 3,
            'retired': 4
        };
        return statusMap[status.toLowerCase()] || 0;
    }

    /**
     * Convert status code to status string
     */
    getAssetStatusName(statusCode) {
        const statusNames = ['available', 'in_use', 'maintenance', 'faulty', 'retired'];
        return statusNames[statusCode] || 'available';
    }

    /**
     * Convert role string to role code
     */
    getUserRoleCode(role) {
        const roleMap = {
            'super_admin': 0,
            'zone_admin': 1,
            'division_supervisor': 2,
            'station_supervisor': 3,
            'inspector': 4,
            'vendor': 5
        };
        return roleMap[role.toLowerCase()] || 4;
    }

    /**
     * Convert condition string to condition code
     */
    getConditionCode(condition) {
        const conditionMap = {
            'good': 0,
            'fair': 1,
            'poor': 2,
            'critical': 3
        };
        return conditionMap[condition.toLowerCase()] || 0;
    }

    /**
     * Get blockchain connection status
     */
    async getStatus() {
        try {
            if (!this.isInitialized) {
                return { connected: false, error: 'Not initialized' };
            }

            if (!this.provider) {
                return { connected: false, error: 'Provider not available' };
            }

            // Test basic connectivity
            const network = await this.provider.getNetwork();
            const blockNumber = await this.provider.getBlockNumber();
            const balance = await this.provider.getBalance(this.signer.address);

            return {
                connected: true,
                network: network.name,
                chainId: network.chainId.toString(),
                blockNumber: blockNumber,
                signerAddress: this.signer.address,
                signerBalance: ethers.formatEther(balance),
                contracts: Object.keys(this.contracts)
            };

        } catch (error) {
            console.error('❌ Blockchain status check failed:', error.message);
            return { connected: false, error: error.message };
        }
    }
}

// Create singleton instance
const blockchainService = new BlockchainService();

export default blockchainService;