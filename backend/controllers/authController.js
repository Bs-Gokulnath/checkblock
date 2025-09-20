import User from '../models/User.js';
import bcrypt from 'bcrypt';
import jwt from 'jsonwebtoken';
import blockchainService from '../services/blockchainService.js';

const register = async (req, res) => {
  try {
    const { name, email, password, role, walletAddress, zone, division, station } = req.body;
    
    console.log('👤 Registering new user:', email);
    
    if (!name || !email || !password || !role) {
      return res.status(400).json({ 
        success: false, 
        message: 'Name, email, password, and role are required' 
      });
    }

    // Check if user already exists
    const exists = await User.findOne({ email });
    if (exists) {
      return res.status(400).json({ 
        success: false, 
        message: 'Email already exists' 
      });
    }

    // Hash password
    const salt = await bcrypt.genSalt(10);
    const passwordHash = await bcrypt.hash(password, salt);

    // Create user in MongoDB first
    const userData = { 
      name, 
      email, 
      role, 
      passwordHash, 
      salt,
      walletAddress,
      zone,
      division,
      station
    };

    const user = new User(userData);

    // 🔗 BLOCKCHAIN INTEGRATION: Register user on blockchain
    let blockchainResult;
    try {
      blockchainResult = await blockchainService.registerUser({
        ...userData,
        walletAddress: walletAddress || undefined // Let blockchain service handle default
      });
      
      console.log('✅ User registered on blockchain:', blockchainResult.transactionHash);
      
      // Update user with blockchain data
      user.blockchainHash = blockchainResult.transactionHash;
      user.blockchainVerified = true;
      
    } catch (blockchainError) {
      console.warn('⚠️ Blockchain user registration failed:', blockchainError.message);
      // Continue with MongoDB registration even if blockchain fails
      user.blockchainVerified = false;
    }

    await user.save();

    // Generate JWT token
    const token = jwt.sign(
      { id: user._id, role: user.role }, 
      process.env.JWT_SECRET, 
      { expiresIn: '24h' }
    );

    console.log('✅ User registered successfully');

    res.status(201).json({ 
      success: true,
      message: 'User registered successfully',
      data: {
        token, 
        user: {
          id: user._id,
          name: user.name,
          email: user.email,
          role: user.role,
          blockchainVerified: user.blockchainVerified
        },
        blockchain: blockchainResult || null
      }
    });

  } catch (err) {
    console.error('❌ User registration error:', err);
    res.status(500).json({ 
      success: false, 
      message: 'Registration failed', 
      error: err.message 
    });
  }
};

const login = async (req, res) => {
  try {
    const { email, password } = req.body;
    
    console.log('🔐 User login attempt:', email);
    
    const user = await User.findOne({ email });
    if (!user) {
      return res.status(400).json({ 
        success: false, 
        message: 'Invalid credentials' 
      });
    }

    const match = await bcrypt.compare(password, user.passwordHash);
    if (!match) {
      return res.status(400).json({ 
        success: false, 
        message: 'Invalid credentials' 
      });
    }

    // Update last login
    user.lastLogin = new Date();
    await user.save();

    const token = jwt.sign(
      { id: user._id, role: user.role }, 
      process.env.JWT_SECRET, 
      { expiresIn: '24h' }
    );

    console.log('✅ User logged in successfully');

    res.json({ 
      success: true,
      message: 'Login successful',
      data: {
        token, 
        user: {
          id: user._id,
          name: user.name,
          email: user.email,
          role: user.role,
          blockchainVerified: user.blockchainVerified,
          lastLogin: user.lastLogin
        }
      }
    });

  } catch (err) {
    console.error('❌ User login error:', err);
    res.status(500).json({ 
      success: false, 
      message: 'Login failed', 
      error: err.message 
    });
  }
};

const me = async (req, res) => {
  try {
    const user = await User.findById(req.user.id).select('-passwordHash -salt');
    
    if (!user) {
      return res.status(404).json({ 
        success: false, 
        message: 'User not found' 
      });
    }

    res.json({ 
      success: true,
      data: { user } 
    });

  } catch (err) {
    console.error('❌ Get user profile error:', err);
    res.status(500).json({ 
      success: false, 
      message: 'Failed to get user profile', 
      error: err.message 
    });
  }
};

/**
 * Verify user on blockchain (manual verification endpoint)
 * POST /api/auth/verify-blockchain
 */
const verifyUserOnBlockchain = async (req, res) => {
  try {
    const userId = req.user.id;
    
    console.log('🔗 Verifying user on blockchain:', userId);
    
    const user = await User.findById(userId);
    if (!user) {
      return res.status(404).json({ 
        success: false, 
        message: 'User not found' 
      });
    }

    if (user.blockchainVerified) {
      return res.json({ 
        success: true, 
        message: 'User already verified on blockchain',
        data: { verified: true }
      });
    }

    // Try to register user on blockchain
    try {
      const blockchainResult = await blockchainService.registerUser({
        name: user.name,
        email: user.email,
        role: user.role,
        walletAddress: user.walletAddress,
        zone: user.zone || '',
        division: user.division || '',
        station: user.station || ''
      });

      // Update user with blockchain data
      user.blockchainHash = blockchainResult.transactionHash;
      user.blockchainVerified = true;
      await user.save();

      console.log('✅ User verified on blockchain');

      res.json({
        success: true,
        message: 'User verified on blockchain successfully',
        data: {
          verified: true,
          blockchain: blockchainResult
        }
      });

    } catch (blockchainError) {
      console.error('❌ Blockchain verification failed:', blockchainError.message);
      res.status(500).json({
        success: false,
        message: 'Blockchain verification failed',
        error: blockchainError.message
      });
    }

  } catch (err) {
    console.error('❌ Blockchain verification error:', err);
    res.status(500).json({ 
      success: false, 
      message: 'Verification failed', 
      error: err.message 
    });
  }
};

export { register, login, me, verifyUserOnBlockchain };