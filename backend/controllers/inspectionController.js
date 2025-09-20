import blockchainService from '../services/blockchainService.js';

/**
 * Create a new inspection record
 * POST /api/inspections
 */
const createInspection = async (req, res) => {
  try {
    const { assetId, inspectorId, status, notes, images, location } = req.body;
    
    console.log('🔍 Creating new inspection for asset:', assetId);
    
    if (!assetId || !inspectorId || !status) {
      return res.status(400).json({
        success: false,
        message: 'Asset ID, inspector ID, and status are required'
      });
    }

    // Prepare inspection data
    const inspectionData = {
      assetId,
      inspectorId,
      status,
      notes: notes || '',
      timestamp: new Date(),
      location: location || '',
      images: images || []
    };

    // 🔗 BLOCKCHAIN INTEGRATION: Create inspection on blockchain
    let blockchainResult;
    try {
      blockchainResult = await blockchainService.createInspection(inspectionData);
      
      console.log('✅ Inspection created on blockchain:', blockchainResult.transactionHash);
      
      const inspectionWithBlockchain = {
        ...inspectionData,
        inspectionId: blockchainResult.inspectionId,
        blockchainHash: blockchainResult.transactionHash,
        blockchainVerified: true
      };

      res.status(201).json({
        success: true,
        message: 'Inspection created successfully',
        data: {
          inspection: inspectionWithBlockchain,
          blockchain: blockchainResult
        }
      });

    } catch (blockchainError) {
      console.error('❌ Blockchain inspection creation failed:', blockchainError.message);
      
      // Return error for inspection creation since this is critical
      res.status(500).json({
        success: false,
        message: 'Failed to create inspection on blockchain',
        error: blockchainError.message
      });
    }

  } catch (err) {
    console.error('❌ Inspection creation error:', err);
    res.status(500).json({
      success: false,
      message: 'Inspection creation failed',
      error: err.message
    });
  }
};

/**
 * Get inspection by ID
 * GET /api/inspections/:id
 */
const getInspection = async (req, res) => {
  try {
    const { id } = req.params;
    
    console.log('📋 Getting inspection:', id);

    // 🔗 BLOCKCHAIN INTEGRATION: Get inspection from blockchain
    try {
      const inspection = await blockchainService.getInspection(id);
      
      if (!inspection) {
        return res.status(404).json({
          success: false,
          message: 'Inspection not found'
        });
      }

      console.log('✅ Inspection retrieved from blockchain');

      res.json({
        success: true,
        data: { inspection }
      });

    } catch (blockchainError) {
      console.error('❌ Blockchain inspection retrieval failed:', blockchainError.message);
      res.status(500).json({
        success: false,
        message: 'Failed to retrieve inspection from blockchain',
        error: blockchainError.message
      });
    }

  } catch (err) {
    console.error('❌ Inspection retrieval error:', err);
    res.status(500).json({
      success: false,
      message: 'Inspection retrieval failed',
      error: err.message
    });
  }
};

/**
 * Get inspections for a specific asset
 * GET /api/inspections/asset/:assetId
 */
const getInspectionsByAsset = async (req, res) => {
  try {
    const { assetId } = req.params;
    
    console.log('📋 Getting inspections for asset:', assetId);

    // 🔗 BLOCKCHAIN INTEGRATION: Get inspections by asset from blockchain
    try {
      const inspections = await blockchainService.getInspectionsByAsset(assetId);
      
      console.log(`✅ Retrieved ${inspections.length} inspections for asset`);

      res.json({
        success: true,
        data: { inspections }
      });

    } catch (blockchainError) {
      console.error('❌ Blockchain inspections retrieval failed:', blockchainError.message);
      res.status(500).json({
        success: false,
        message: 'Failed to retrieve inspections from blockchain',
        error: blockchainError.message
      });
    }

  } catch (err) {
    console.error('❌ Asset inspections retrieval error:', err);
    res.status(500).json({
      success: false,
      message: 'Asset inspections retrieval failed',
      error: err.message
    });
  }
};

/**
 * Get inspections by inspector
 * GET /api/inspections/inspector/:inspectorId
 */
const getInspectionsByInspector = async (req, res) => {
  try {
    const { inspectorId } = req.params;
    
    console.log('📋 Getting inspections by inspector:', inspectorId);

    // 🔗 BLOCKCHAIN INTEGRATION: Get inspections by inspector from blockchain
    try {
      const inspections = await blockchainService.getInspectionsByInspector(inspectorId);
      
      console.log(`✅ Retrieved ${inspections.length} inspections by inspector`);

      res.json({
        success: true,
        data: { inspections }
      });

    } catch (blockchainError) {
      console.error('❌ Blockchain inspector inspections retrieval failed:', blockchainError.message);
      res.status(500).json({
        success: false,
        message: 'Failed to retrieve inspector inspections from blockchain',
        error: blockchainError.message
      });
    }

  } catch (err) {
    console.error('❌ Inspector inspections retrieval error:', err);
    res.status(500).json({
      success: false,
      message: 'Inspector inspections retrieval failed',
      error: err.message
    });
  }
};

/**
 * Verify inspection data integrity
 * GET /api/inspections/:id/verify
 */
const verifyInspection = async (req, res) => {
  try {
    const { id } = req.params;
    
    console.log('🔍 Verifying inspection:', id);

    // 🔗 BLOCKCHAIN INTEGRATION: Verify inspection on blockchain
    try {
      const verification = await blockchainService.verifyInspectionData(id);
      
      console.log('✅ Inspection verification completed');

      res.json({
        success: true,
        message: 'Inspection verification completed',
        data: { verification }
      });

    } catch (blockchainError) {
      console.error('❌ Blockchain inspection verification failed:', blockchainError.message);
      res.status(500).json({
        success: false,
        message: 'Failed to verify inspection on blockchain',
        error: blockchainError.message
      });
    }

  } catch (err) {
    console.error('❌ Inspection verification error:', err);
    res.status(500).json({
      success: false,
      message: 'Inspection verification failed',
      error: err.message
    });
  }
};

export {
  createInspection,
  getInspection,
  getInspectionsByAsset,
  getInspectionsByInspector,
  verifyInspection
};