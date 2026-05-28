'use strict';

const router = require('express').Router();
const { body } = require('express-validator');
const rateLimit = require('express-rate-limit');
const ctrl = require('../controllers/auth.controller');
const { authenticate } = require('../middleware/auth.middleware');

const loginLimiter = rateLimit({ windowMs: 60_000, max: 10, standardHeaders: true });

router.post('/register', loginLimiter, [
  body('email').isEmail().withMessage('Email invalide'),
  body('password').isLength({ min: 8 }).withMessage('Mot de passe min 8 caractères'),
  body('firstName').optional().isString(),
  body('lastName').optional().isString(),
  body('phone').optional().isString(),
  body('role').optional().isIn(['client', 'agent', 'owner']),
], ctrl.register);

router.post('/login', loginLimiter, [
  body('email').isEmail(),
  body('password').isString().isLength({ min: 1 }),
], ctrl.login);

router.post('/refresh', ctrl.refresh);
router.post('/logout', ctrl.logout);
router.get('/me', authenticate, ctrl.me);

router.post('/forgot-password', [body('email').isEmail()], ctrl.forgotPassword);
router.post('/reset-password', [
  body('email').isEmail(),
  body('code').isLength({ min: 4, max: 8 }),
  body('password').isLength({ min: 8 }),
], ctrl.resetPassword);

router.post('/email/send-otp', authenticate, ctrl.sendEmailOtp);
router.post('/verify-email', authenticate, [body('code').isLength({ min: 4, max: 8 })], ctrl.verifyEmail);
router.post('/phone/send-otp', authenticate, ctrl.sendPhoneOtp);
router.post('/verify-phone', authenticate, [body('code').isLength({ min: 4, max: 8 })], ctrl.verifyPhone);

// OAuth (préparé pour Phase 2)
router.post('/oauth/google', ctrl.oauthGoogle);
router.post('/oauth/apple', ctrl.oauthApple);

module.exports = router;
