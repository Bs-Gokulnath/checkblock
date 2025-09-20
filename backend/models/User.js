import mongoose from 'mongoose';

const userSchema = new mongoose.Schema({
  // Core user information
  name: { type: String, required: true },
  email: { type: String, unique: true, required: true },
  phone: { type: String },
  passwordHash: { type: String },
  salt: { type: String },
  authProvider: { type: String, default: 'local' },
  
  // Role and permissions
  role: { 
    type: String, 
    enum: ['super_admin', 'zone_admin', 'division_admin', 'station_supervisor', 'inspector','vendor','manufacturer'], 
    required: true 
  },
  permissions: [String],
  status: { type: String, default: 'active' },
  
  // Organizational hierarchy
  zoneId: { type: mongoose.Schema.Types.ObjectId, ref: 'Zone' },
  divisionId: { type: mongoose.Schema.Types.ObjectId, ref: 'Division' },
  stationId: { type: mongoose.Schema.Types.ObjectId, ref: 'Station' },
  vendorId: { type: mongoose.Schema.Types.ObjectId, ref: 'Vendor' },
  designation: { type: String },
  department: { type: String },
  
  // Blockchain integration fields
  walletAddress: { type: String, unique: true, sparse: true }, // Ethereum wallet address for blockchain operations
  blockchainUserId: { type: String }, // User ID on blockchain
  blockchainHash: { type: String }, // Transaction hash when user was registered on blockchain
  blockchainVerified: { type: Boolean, default: false }, // Whether user is verified on blockchain
  
  // Activity tracking
  lastLogin: { type: Date },
  createdBy: { type: mongoose.Schema.Types.ObjectId, ref: 'User' },
  
  // Profile and location
  profilePic: { type: Buffer },
  location: {
    lat: Number,
    lng: Number
  },
  deviceId: String,
  
  // Timestamps
  createdAt: { type: Date, default: Date.now },
  updatedAt: { type: Date, default: Date.now }
});

export default mongoose.model('User', userSchema);
