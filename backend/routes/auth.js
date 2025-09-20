import express from 'express';
const router = express.Router();
import { register, login, me, verifyUserOnBlockchain } from '../controllers/authController.js';
import authMiddleware from '../middleware/auth.js';

router.post('/register', register);
router.post('/login', login);
router.get('/me', authMiddleware, me);
router.post('/verify-blockchain', authMiddleware, verifyUserOnBlockchain);

export default router;
