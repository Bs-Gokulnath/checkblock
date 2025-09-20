import express from 'express';
import {
  createAsset,
  getAsset,
  getAllAssets,
  updateAssetStatus,
  getAssetHistory,
  verifyAsset
} from '../controllers/assetController.js';
import auth from '../middleware/auth.js';

const router = express.Router();

/**
 * Asset Management Routes with Blockchain Integration
 * All routes are protected and require authentication
 */

// Create new asset
// POST /api/assets
router.post('/', auth, createAsset);

// Get all assets with pagination and filters
// GET /api/assets?page=1&limit=10&status=available&category=track
router.get('/', auth, getAllAssets);

// Get specific asset by QR code or UUID
// GET /api/assets/:identifier
router.get('/:identifier', auth, getAsset);

// Update asset status
// PUT /api/assets/:identifier/status
router.put('/:identifier/status', auth, updateAssetStatus);

// Get asset history/audit trail
// GET /api/assets/:identifier/history
router.get('/:identifier/history', auth, getAssetHistory);

// Verify asset data integrity with blockchain
// GET /api/assets/:identifier/verify
router.get('/:identifier/verify', auth, verifyAsset);

export default router;