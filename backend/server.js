// const express = require('express');
// const dotenv = require('dotenv');
// const helmet = require('helmet');
// const morgan = require('morgan');
// const cors = require('cors');
// const path = require('path');


// dotenv.config();
// const connectDB = require('./config/db');
// const routes = require('./routes');


// const app = express();
// const PORT = process.env.PORT || 4000;


// connectDB();
// app.use(helmet());
// app.use(cors());
// app.use(express.json({ limit: '10mb' }));
// app.use(express.urlencoded({ extended: true }));
// app.use(morgan('dev'));
// app.use('/uploads', express.static(path.join(__dirname, '..', process.env.UPLOAD_DIR || 'uploads')));
// app.use('/api', routes);
// app.get('/', (req, res) => res.json({ success: true, message: 'SIH PS21 Backend' }));
// app.use((err, req, res, next) => { console.error(err); res.status(err.status||500).json({ success:false, message: err.message||'Server error' }); });


import express from "express";
import mongoose from "mongoose";
import dotenv from "dotenv";
import cors from "cors";

import authRoutes from "./routes/auth.js";
import assetRoutes from "./routes/Asset.js"; 
import inspectionRoutes from "./routes/inspection.js";
import userRoutes from "./routes/userRoutes.js";
import blockchainService from "./services/blockchainService.js";
 

dotenv.config();
const app = express();


// middleware
app.use(express.json());
app.use(cors());

// DB connection with error handling
mongoose.connect(process.env.MONGODB_URI || process.env.MONGO_URI)
  .then(() => console.log('✅ MongoDB Connected'))
  .catch(err => {
    console.error('❌ MongoDB connection error:', err.message);
    console.log('⚠️ Continuing without MongoDB - blockchain features will still work');
  });

// Handle MongoDB connection errors gracefully
mongoose.connection.on('error', (err) => {
  console.error('❌ MongoDB runtime error:', err.message);
});

mongoose.connection.on('disconnected', () => {
  console.log('⚠️ MongoDB disconnected');
});

// Initialize blockchain service
blockchainService.initialize()
  .then(() => console.log('✅ Blockchain service ready'))
  .catch(err => console.error('❌ Blockchain service error:', err));

// test route
app.get('/', (req, res) => {
  res.send('Backend is running 🚀');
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

app.use('/api/auth', authRoutes);
app.use('/api/assets', assetRoutes);
app.use('/api/inspections', inspectionRoutes);
app.use('/api/users', userRoutes);

const PORT = process.env.PORT || 4000;
app.listen(PORT, '127.0.0.1', () => {
  console.log(`Server running on 127.0.0.1:${PORT}`);
});

// Add error handling
process.on('uncaughtException', (error) => {
  console.error('❌ Uncaught Exception:', error);
  process.exit(1);
});

process.on('unhandledRejection', (reason, promise) => {
  console.error('❌ Unhandled Rejection at:', promise, 'reason:', reason);
  process.exit(1);
});
