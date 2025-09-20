import express from 'express';
const router = express.Router();
import {
  createInspection,
  getInspection,
  getInspectionsByAsset,
  getInspectionsByInspector,
  verifyInspection
} from '../controllers/inspectionController.js';
import authMiddleware from '../middleware/auth.js';

// All inspection routes require authentication
router.use(authMiddleware);

/**
 * 🔗 BLOCKCHAIN-INTEGRATED INSPECTION ROUTES
 * All inspection data is stored on the blockchain for immutable audit trails
 */

// Create new inspection
router.post('/', createInspection);

// Get inspection by ID
router.get('/:id', getInspection);

// Get inspections for a specific asset
router.get('/asset/:assetId', getInspectionsByAsset);

// Get inspections by inspector
router.get('/inspector/:inspectorId', getInspectionsByInspector);

// Verify inspection data integrity
router.get('/:id/verify', verifyInspection);

export default router;