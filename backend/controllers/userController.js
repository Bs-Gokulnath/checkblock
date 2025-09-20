import User from '../models/User.js';
import blockchainService from '../services/blockchainService.js';

/**
 * Get all users (admin only)
 * GET /api/users
 */
const getAllUsers = async (req, res) => {
  try {
    console.log('👥 Getting all users');
    
    // Check if user has admin role
    if (req.user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'Access denied. Admin role required.'
      });
    }

    const users = await User.find({}).select('-passwordHash -salt');
    
    console.log(`✅ Retrieved ${users.length} users`);

    res.json({
      success: true,
      data: { users }
    });

  } catch (err) {
    console.error('❌ Get users error:', err);
    res.status(500).json({
      success: false,
      message: 'Failed to retrieve users',
      error: err.message
    });
  }
};

/**
 * Get user by ID
 * GET /api/users/:id
 */
const getUserById = async (req, res) => {
  try {
    const { id } = req.params;
    
    console.log('👤 Getting user:', id);
    
    // Users can only access their own profile unless they're admin
    if (req.user.id !== id && req.user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'Access denied. You can only access your own profile.'
      });
    }

    const user = await User.findById(id).select('-passwordHash -salt');
    
    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'User not found'
      });
    }

    console.log('✅ User retrieved successfully');

    res.json({
      success: true,
      data: { user }
    });

  } catch (err) {
    console.error('❌ Get user error:', err);
    res.status(500).json({
      success: false,
      message: 'Failed to retrieve user',
      error: err.message
    });
  }
};

/**
 * Update user profile
 * PUT /api/users/:id
 */
const updateUser = async (req, res) => {
  try {
    const { id } = req.params;
    const updates = req.body;
    
    console.log('✏️ Updating user:', id);
    
    // Users can only update their own profile unless they're admin
    if (req.user.id !== id && req.user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'Access denied. You can only update your own profile.'
      });
    }

    // Prevent updating sensitive fields
    delete updates.passwordHash;
    delete updates.salt;
    delete updates.blockchainHash;
    delete updates.blockchainVerified;
    
    // Only admins can update roles
    if (updates.role && req.user.role !== 'admin') {
      delete updates.role;
    }

    const user = await User.findByIdAndUpdate(
      id, 
      { ...updates, updatedAt: new Date() }, 
      { new: true, runValidators: true }
    ).select('-passwordHash -salt');

    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'User not found'
      });
    }

    console.log('✅ User updated successfully');

    res.json({
      success: true,
      message: 'User updated successfully',
      data: { user }
    });

  } catch (err) {
    console.error('❌ Update user error:', err);
    res.status(500).json({
      success: false,
      message: 'Failed to update user',
      error: err.message
    });
  }
};

/**
 * Get user's blockchain verification status
 * GET /api/users/:id/blockchain-status
 */
const getBlockchainStatus = async (req, res) => {
  try {
    const { id } = req.params;
    
    console.log('🔗 Getting blockchain status for user:', id);
    
    // Users can only check their own status unless they're admin
    if (req.user.id !== id && req.user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'Access denied. You can only check your own blockchain status.'
      });
    }

    const user = await User.findById(id);
    
    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'User not found'
      });
    }

    // 🔗 BLOCKCHAIN INTEGRATION: Check user status on blockchain
    let blockchainStatus = null;
    try {
      if (user.blockchainVerified && user.blockchainHash) {
        blockchainStatus = await blockchainService.verifyUserData(id);
      }
    } catch (blockchainError) {
      console.warn('⚠️ Blockchain status check failed:', blockchainError.message);
    }

    console.log('✅ Blockchain status retrieved');

    res.json({
      success: true,
      data: {
        blockchainVerified: user.blockchainVerified,
        blockchainHash: user.blockchainHash,
        walletAddress: user.walletAddress,
        blockchainStatus
      }
    });

  } catch (err) {
    console.error('❌ Get blockchain status error:', err);
    res.status(500).json({
      success: false,
      message: 'Failed to get blockchain status',
      error: err.message
    });
  }
};

/**
 * Get users by role
 * GET /api/users/role/:role
 */
const getUsersByRole = async (req, res) => {
  try {
    const { role } = req.params;
    
    console.log('👥 Getting users by role:', role);
    
    // Only admins can query users by role
    if (req.user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'Access denied. Admin role required.'
      });
    }

    const users = await User.find({ role }).select('-passwordHash -salt');
    
    console.log(`✅ Retrieved ${users.length} users with role: ${role}`);

    res.json({
      success: true,
      data: { users }
    });

  } catch (err) {
    console.error('❌ Get users by role error:', err);
    res.status(500).json({
      success: false,
      message: 'Failed to retrieve users by role',
      error: err.message
    });
  }
};

/**
 * Delete user (admin only)
 * DELETE /api/users/:id
 */
const deleteUser = async (req, res) => {
  try {
    const { id } = req.params;
    
    console.log('🗑️ Deleting user:', id);
    
    // Only admins can delete users
    if (req.user.role !== 'admin') {
      return res.status(403).json({
        success: false,
        message: 'Access denied. Admin role required.'
      });
    }

    // Prevent admin from deleting themselves
    if (req.user.id === id) {
      return res.status(400).json({
        success: false,
        message: 'You cannot delete your own account.'
      });
    }

    const user = await User.findByIdAndDelete(id);
    
    if (!user) {
      return res.status(404).json({
        success: false,
        message: 'User not found'
      });
    }

    console.log('✅ User deleted successfully');

    res.json({
      success: true,
      message: 'User deleted successfully'
    });

  } catch (err) {
    console.error('❌ Delete user error:', err);
    res.status(500).json({
      success: false,
      message: 'Failed to delete user',
      error: err.message
    });
  }
};

export {
  getAllUsers,
  getUserById,
  updateUser,
  getBlockchainStatus,
  getUsersByRole,
  deleteUser
};