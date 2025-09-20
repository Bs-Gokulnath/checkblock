import express from 'express';
const router = express.Router();
import {
  getAllUsers,
  getUserById,
  updateUser,
  getBlockchainStatus,
  getUsersByRole,
  deleteUser
} from '../controllers/userController.js';
import authMiddleware from '../middleware/auth.js';

// All user routes require authentication
router.use(authMiddleware);

/**
 * 🔗 BLOCKCHAIN-INTEGRATED USER ROUTES
 * User management with blockchain verification and role-based access control
 */

// Get all users (admin only)
router.get('/', getAllUsers);

// Get users by role (admin only)
router.get('/role/:role', getUsersByRole);

// Get user by ID
router.get('/:id', getUserById);

// Update user profile
router.put('/:id', updateUser);

// Get user's blockchain verification status
router.get('/:id/blockchain-status', getBlockchainStatus);

// Delete user (admin only)
router.delete('/:id', deleteUser);

export default router;