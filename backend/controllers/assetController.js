import Asset from '../models/assets/Asset.js';
import blockchainService from '../services/blockchainService.js';

/**
 * Asset Controller - Handles asset management with blockchain integration
 * All asset operations are dual-stored: MongoDB for quick queries, Blockchain for immutability
 */

/**
 * Create a new asset
 * POST /api/assets
 */
export const createAsset = async (req, res) => {
  try {
    const assetData = req.body;
    
    console.log('📝 Creating new asset:', assetData.qrCode);

    // Validate required fields
    if (!assetData.qrCode || !assetData.name) {
      return res.status(400).json({
        success: false,
        message: 'QR code and name are required'
      });
    }

    // Check if asset already exists in MongoDB
    const existingAsset = await Asset.findOne({ qrCode: assetData.qrCode });
    if (existingAsset) {
      return res.status(400).json({
        success: false,
        message: 'Asset with this QR code already exists'
      });
    }

    // 🔗 BLOCKCHAIN INTEGRATION: Create asset on blockchain first
    let blockchainResult;
    try {
      blockchainResult = await blockchainService.createAsset(assetData);
      console.log('✅ Asset created on blockchain:', blockchainResult.transactionHash);
    } catch (blockchainError) {
      console.error('❌ Blockchain asset creation failed:', blockchainError.message);
      return res.status(500).json({
        success: false,
        message: 'Failed to create asset on blockchain',
        error: blockchainError.message
      });
    }

    // Create asset in MongoDB with blockchain data
    const asset = new Asset({
      ...assetData,
      // Add blockchain-specific fields
      uuid: blockchainResult.uuid,
      blockchainHash: blockchainResult.transactionHash,
      dataHash: blockchainResult.dataHash,
      blockNumber: blockchainResult.blockNumber,
      // Add creation metadata
      createdAt: new Date(),
      lastUpdated: new Date(),
      history: [{
        action: 'CREATED',
        timestamp: new Date(),
        blockchainTx: blockchainResult.transactionHash
      }]
    });

    await asset.save();

    console.log('✅ Asset saved to MongoDB with blockchain reference');

    res.status(201).json({
      success: true,
      message: 'Asset created successfully',
      data: {
        asset: asset,
        blockchain: blockchainResult
      }
    });

  } catch (error) {
    console.error('❌ Asset creation error:', error);
    res.status(500).json({
      success: false,
      message: 'Failed to create asset',
      error: error.message
    });
  }
};

/**
 * Get asset by QR code or UUID
 * GET /api/assets/:identifier
 */
export const getAsset = async (req, res) => {
  try {
    const { identifier } = req.params;
    
    console.log('🔍 Fetching asset:', identifier);

    // Try to find asset in MongoDB by QR code or UUID
    let asset = await Asset.findOne({
      $or: [
        { qrCode: identifier },
        { uuid: identifier }
      ]
    });

    if (!asset) {
      return res.status(404).json({
        success: false,
        message: 'Asset not found'
      });
    }

    // 🔗 BLOCKCHAIN INTEGRATION: Verify asset data with blockchain
    let blockchainAsset;
    try {
      blockchainAsset = await blockchainService.getAsset(asset.qrCode);
      console.log('✅ Asset verified on blockchain');
      
      // Compare data integrity
      const dataMatch = blockchainAsset.name === asset.name && 
                       blockchainAsset.category === asset.category;
      
      if (!dataMatch) {
        console.warn('⚠️ Data mismatch between MongoDB and blockchain');
      }

    } catch (blockchainError) {
      console.warn('⚠️ Could not verify asset on blockchain:', blockchainError.message);
      blockchainAsset = null;
    }

    res.json({
      success: true,
      data: {
        asset: asset,
        blockchain: blockchainAsset,
        verified: !!blockchainAsset
      }
    });

  } catch (error) {
    console.error('❌ Asset fetch error:', error);
    res.status(500).json({
      success: false,
      message: 'Failed to fetch asset',
      error: error.message
    });
  }
};

/**
 * Update asset status
 * PUT /api/assets/:identifier/status
 */
export const updateAssetStatus = async (req, res) => {
  try {
    const { identifier } = req.params;
    const { status, remarks } = req.body;
    
    console.log('🔄 Updating asset status:', identifier, status);

    // Validate status
    const validStatuses = ['available', 'in_use', 'maintenance', 'faulty', 'retired'];
    if (!validStatuses.includes(status)) {
      return res.status(400).json({
        success: false,
        message: 'Invalid status. Must be one of: ' + validStatuses.join(', ')
      });
    }

    // Find asset in MongoDB
    const asset = await Asset.findOne({
      $or: [
        { qrCode: identifier },
        { uuid: identifier }
      ]
    });

    if (!asset) {
      return res.status(404).json({
        success: false,
        message: 'Asset not found'
      });
    }

    // 🔗 BLOCKCHAIN INTEGRATION: Update status on blockchain first
    let blockchainResult;
    try {
      blockchainResult = await blockchainService.updateAssetStatus(
        asset.qrCode,
        status,
        remarks || 'Status updated via API'
      );
      console.log('✅ Asset status updated on blockchain:', blockchainResult.transactionHash);
    } catch (blockchainError) {
      console.error('❌ Blockchain status update failed:', blockchainError.message);
      return res.status(500).json({
        success: false,
        message: 'Failed to update asset status on blockchain',
        error: blockchainError.message
      });
    }

    // Update asset in MongoDB
    const previousStatus = asset.status;
    asset.status = status;
    asset.lastUpdated = new Date();
    
    // Add to history
    asset.history.push({
      action: `STATUS_CHANGED_${previousStatus.toUpperCase()}_TO_${status.toUpperCase()}`,
      timestamp: new Date(),
      blockchainTx: blockchainResult.transactionHash,
      remarks: remarks
    });

    await asset.save();

    console.log('✅ Asset status updated in MongoDB');

    res.json({
      success: true,
      message: 'Asset status updated successfully',
      data: {
        asset: asset,
        blockchain: blockchainResult,
        previousStatus: previousStatus,
        newStatus: status
      }
    });

  } catch (error) {
    console.error('❌ Asset status update error:', error);
    res.status(500).json({
      success: false,
      message: 'Failed to update asset status',
      error: error.message
    });
  }
};

/**
 * Get all assets with pagination
 * GET /api/assets
 */
export const getAllAssets = async (req, res) => {
  try {
    const { page = 1, limit = 10, status, category, location } = req.query;
    
    console.log('📋 Fetching assets list');

    // Build filter
    const filter = {};
    if (status) filter.status = status;
    if (category) filter.category = { $regex: category, $options: 'i' };
    if (location) filter.location = { $regex: location, $options: 'i' };

    // Calculate pagination
    const skip = (page - 1) * limit;

    // Fetch assets from MongoDB
    const assets = await Asset.find(filter)
      .sort({ createdAt: -1 })
      .limit(parseInt(limit))
      .skip(skip);

    const total = await Asset.countDocuments(filter);

    console.log(`✅ Found ${assets.length} assets`);

    res.json({
      success: true,
      data: {
        assets: assets,
        pagination: {
          currentPage: parseInt(page),
          totalPages: Math.ceil(total / limit),
          totalAssets: total,
          hasNextPage: skip + assets.length < total,
          hasPrevPage: page > 1
        }
      }
    });

  } catch (error) {
    console.error('❌ Assets list fetch error:', error);
    res.status(500).json({
      success: false,
      message: 'Failed to fetch assets',
      error: error.message
    });
  }
};

/**
 * Get asset history
 * GET /api/assets/:identifier/history
 */
export const getAssetHistory = async (req, res) => {
  try {
    const { identifier } = req.params;
    
    console.log('📚 Fetching asset history:', identifier);

    // Find asset in MongoDB
    const asset = await Asset.findOne({
      $or: [
        { qrCode: identifier },
        { uuid: identifier }
      ]
    });

    if (!asset) {
      return res.status(404).json({
        success: false,
        message: 'Asset not found'
      });
    }

    // Note: In future, we could also fetch blockchain transaction history
    // for complete audit trail verification

    res.json({
      success: true,
      data: {
        assetId: asset.qrCode,
        uuid: asset.uuid,
        history: asset.history.sort((a, b) => new Date(b.timestamp) - new Date(a.timestamp))
      }
    });

  } catch (error) {
    console.error('❌ Asset history fetch error:', error);
    res.status(500).json({
      success: false,
      message: 'Failed to fetch asset history',
      error: error.message
    });
  }
};

/**
 * Verify asset data integrity with blockchain
 * GET /api/assets/:identifier/verify
 */
export const verifyAsset = async (req, res) => {
  try {
    const { identifier } = req.params;
    
    console.log('🔐 Verifying asset integrity:', identifier);

    // Find asset in MongoDB
    const asset = await Asset.findOne({
      $or: [
        { qrCode: identifier },
        { uuid: identifier }
      ]
    });

    if (!asset) {
      return res.status(404).json({
        success: false,
        message: 'Asset not found'
      });
    }

    // 🔗 BLOCKCHAIN INTEGRATION: Get asset from blockchain for verification
    try {
      const blockchainAsset = await blockchainService.getAsset(asset.qrCode);
      
      // Verify data integrity
      const verification = {
        uuid: {
          mongodb: asset.uuid,
          blockchain: blockchainAsset.uuid,
          match: asset.uuid === blockchainAsset.uuid
        },
        name: {
          mongodb: asset.name,
          blockchain: blockchainAsset.name,
          match: asset.name === blockchainAsset.name
        },
        category: {
          mongodb: asset.category,
          blockchain: blockchainAsset.category,
          match: asset.category === blockchainAsset.category
        },
        status: {
          mongodb: asset.status,
          blockchain: blockchainAsset.status,
          match: asset.status === blockchainAsset.status
        }
      };

      const allMatch = Object.values(verification).every(item => item.match);

      console.log(`✅ Asset verification complete. Integrity: ${allMatch ? 'VERIFIED' : 'MISMATCH'}`);

      res.json({
        success: true,
        data: {
          assetId: asset.qrCode,
          verified: allMatch,
          verification: verification,
          blockchainData: blockchainAsset
        }
      });

    } catch (blockchainError) {
      console.error('❌ Blockchain verification failed:', blockchainError.message);
      res.status(500).json({
        success: false,
        message: 'Failed to verify asset on blockchain',
        error: blockchainError.message
      });
    }

  } catch (error) {
    console.error('❌ Asset verification error:', error);
    res.status(500).json({
      success: false,
      message: 'Failed to verify asset',
      error: error.message
    });
  }
};