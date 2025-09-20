import express from 'express';
import cors from 'cors';

const app = express();

// Basic middleware
app.use(cors());
app.use(express.json());

// Simple test route
app.get('/', (req, res) => {
  console.log('Root endpoint called');
  res.send('Test server is running 🚀');
});

// Test blockchain endpoint (no actual blockchain calls)
app.get('/api/test', (req, res) => {
  console.log('Test endpoint called');
  res.json({ success: true, message: 'Test endpoint working' });
});

const PORT = 5001;
app.listen(PORT, '127.0.0.1', () => {
  console.log(`Test server running on 127.0.0.1:${PORT}`);
});