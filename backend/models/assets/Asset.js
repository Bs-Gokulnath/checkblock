import mongoose from "mongoose";

const assetSchema = new mongoose.Schema({
  // Core asset information
  qrCode: { type: String, unique: true, required: true },
  uuid: { type: String, unique: true }, // UUID from blockchain/QR system
  name: { type: String, required: true },
  category: String,
  status: { type: String, enum: ["available", "in_use", "maintenance", "faulty", "retired"], default: "available" },
  location: String,
  
  // Asset lifecycle dates
  installedOn: { type: Date, default: Date.now },
  warrantyEndsOn: { type: Date, default: Date.now },
  expectedLifeYears: { type: Number, default: 5 },
  manufacturingDate: { type: Date, default: Date.now },
  installationDate: { type: Date, default: Date.now },
  
  // Asset details
  specifications: { type: Object, default: {} },
  manufacturer: { type: String, default: "" },
  batchNumber: { type: String, default: "" },

  // Blockchain integration fields
  blockchainHash: { type: String }, // Transaction hash when asset was created on blockchain
  dataHash: { type: String }, // Data integrity hash from blockchain
  blockNumber: { type: Number }, // Block number where asset was recorded
  verified: { type: Boolean, default: false }, // Whether asset has been verified on blockchain

  // Tracking and history
  lastUpdated: { type: Date, default: Date.now },
  createdAt: { type: Date, default: Date.now },
  history: [
    {
      action: String,
      userId: { type: mongoose.Schema.Types.ObjectId, ref: "User" },
      timestamp: { type: Date, default: Date.now },
      blockchainTx: String, // Transaction hash for blockchain operations
      remarks: String
    }
  ]
});

export default mongoose.model("Asset", assetSchema);
