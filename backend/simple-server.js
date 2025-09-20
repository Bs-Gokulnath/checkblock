import express from "express";
import dotenv from "dotenv";
import cors from "cors";
import blockchainService from "./services/blockchainService.js";

dotenv.config();
const app = express();

// middleware
app.use(express.json());
app.use(cors());

// Initialize blockchain service
blockchainService.initialize()
  .then(() => console.log('✅ Blockchain service ready'))
  .catch(err => console.error('❌ Blockchain service error:', err));

// test route
app.get('/', (req, res) => {
  res.json({ 
    success: true, 
    message: 'Backend is running 🚀',
    blockchain: 'connected'
  });
});

// Blockchain status endpoint
app.get('/api/blockchain/status', async (req, res) => {
  try {
    console.log('🔍 Blockchain status endpoint called');
    
    if (!blockchainService) {
      return res.status(500).json({ 
        success: false, 
        message: 'Blockchain service not available' 
      });
    }

    const status = await blockchainService.getStatus();
    console.log('📊 Status result:', JSON.stringify(status, null, 2));
    
    res.json({ success: true, blockchain: status });
  } catch (error) {
    console.error('❌ Status endpoint error:', error.message);
    console.error('Stack trace:', error.stack);
    res.status(500).json({ success: false, message: error.message });
  }
});

// Simple user registration endpoint (without MongoDB for now)
app.post('/api/auth/register', async (req, res) => {
  try {
    console.log('👤 Registration request:', req.body);
    
    const { name, email, password, role, walletAddress, zone, division, station } = req.body;
    
    // Basic validation
    if (!name || !email || !password || !role) {
      return res.status(400).json({ 
        success: false, 
        message: 'Name, email, password, and role are required' 
      });
    }

    // Simulate blockchain registration
    try {
      console.log('🔗 Simulating blockchain user registration...');
      
      // For now, just return success without actually calling blockchain
      // since we don't have contracts deployed
      const mockUser = {
        id: Date.now().toString(),
        name,
        email,
        role,
        walletAddress,
        zone,
        division,
        station,
        blockchainVerified: true,
        blockchainHash: '0x' + Math.random().toString(16).substr(2, 64)
      };

      console.log('✅ User registration successful (simulated)');
      
      res.status(201).json({
        success: true,
        message: 'User registered successfully (blockchain simulation)',
        user: mockUser,
        note: 'MongoDB not connected - this is a blockchain-only test'
      });
      
    } catch (blockchainError) {
      console.error('❌ Blockchain registration error:', blockchainError.message);
      res.status(500).json({
        success: false,
        message: 'Blockchain registration failed: ' + blockchainError.message
      });
    }
    
  } catch (error) {
    console.error('❌ Registration error:', error.message);
    res.status(500).json({
      success: false,
      message: 'Registration failed: ' + error.message
    });
  }
});

const PORT = process.env.PORT || 5000;
app.listen(PORT, '127.0.0.1', () => {
  console.log(`Server running on 127.0.0.1:${PORT}`);
});

// Add error handling
process.on('uncaughtException', (error) => {
  console.error('❌ Uncaught Exception:', error);
});

process.on('unhandledRejection', (reason, promise) => {
  console.error('❌ Unhandled Rejection at:', promise, 'reason:', reason);
});