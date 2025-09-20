const express = require('express');

const app = express();

app.get('/', (req, res) => {
  console.log('Root endpoint called');
  res.send('Simple test server is running 🚀');
});

const PORT = 5002;
app.listen(PORT, '127.0.0.1', () => {
  console.log(`Simple server running on 127.0.0.1:${PORT}`);
});

// Add error handling
process.on('uncaughtException', (error) => {
  console.error('Uncaught Exception:', error);
});

process.on('unhandledRejection', (reason, promise) => {
  console.error('Unhandled Rejection at:', promise, 'reason:', reason);
});