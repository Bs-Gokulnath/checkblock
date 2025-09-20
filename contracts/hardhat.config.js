require("@nomicfoundation/hardhat-toolbox");
require("dotenv").config();

/** @type import('hardhat/config').HardhatUserConfig */
module.exports = {
  // Solidity compiler configuration
  solidity: {
    compilers: [
      {
        version: "0.8.19",
        settings: {
          optimizer: {
            enabled: true,
            runs: 1, // Reduce runs to optimize for smaller contract size
          },
          viaIR: true, // Enable intermediate representation to fix stack too deep errors
        },
      },
      {
        version: "0.8.20",
        settings: {
          optimizer: {
            enabled: true,
            runs: 1,
          },
          viaIR: true,
        },
      }
    ],
  },

  // Network configurations
  networks: {
    // Default Hardhat network (in-memory)
    hardhat: {
      chainId: 31337,
      accounts: {
        mnemonic: "test test test test test test test test test test test junk",
        count: 20, // Generate 20 test accounts
        accountsBalance: "10000000000000000000000", // 10,000 ETH per account
      },
      // Gas settings for local testing
      gas: 30000000,
      gasPrice: 20000000000, // 20 gwei
      blockGasLimit: 30000000,
      allowUnlimitedContractSize: true, // Allow large contracts for development
    },

    // Local Hardhat node (when running `npx hardhat node`)
    localhost: {
      url: "http://127.0.0.1:8545",
      chainId: 31337,
      gas: 30000000,
      gasPrice: 20000000000,
      timeout: 60000,
      allowUnlimitedContractSize: true, // Allow large contracts for development
    },

    // Testnet configurations (commented out for now)
    /*
    sepolia: {
      url: process.env.SEPOLIA_RPC_URL || "",
      accounts: process.env.PRIVATE_KEY ? [process.env.PRIVATE_KEY] : [],
      chainId: 11155111,
    },
    
    mumbai: {
      url: process.env.MUMBAI_RPC_URL || "",
      accounts: process.env.PRIVATE_KEY ? [process.env.PRIVATE_KEY] : [],
      chainId: 80001,
    },
    */
  },

  // Gas reporter configuration (for cost analysis)
  gasReporter: {
    enabled: process.env.REPORT_GAS !== undefined,
    currency: "USD",
    gasPrice: 20, // gwei
    coinmarketcap: process.env.COINMARKETCAP_API_KEY,
  },

  // Etherscan verification (for testnet/mainnet)
  etherscan: {
    apiKey: {
      sepolia: process.env.ETHERSCAN_API_KEY || "",
      polygonMumbai: process.env.POLYGONSCAN_API_KEY || "",
    },
  },

  // Path configurations
  paths: {
    sources: "./contracts",
    tests: "./test",
    cache: "./cache",
    artifacts: "./artifacts",
  },

  // Mocha testing framework configuration
  mocha: {
    timeout: 40000, // 40 seconds timeout for tests
    bail: false, // Continue running tests even if one fails
  },

  // TypeChain configuration for type-safe contract interactions
  typechain: {
    outDir: "typechain-types",
    target: "ethers-v6",
    alwaysGenerateOverloads: false,
    externalArtifacts: ["externalArtifacts/*.json"],
    dontOverrideCompile: false,
  },
};