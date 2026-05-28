'use strict';

const router = require('express').Router();
const { body } = require('express-validator');
const { authenticate } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/user.controller');

router.put('/me', authenticate, ctrl.updateProfile);
router.put('/me/password', authenticate, [
  body('currentPassword').isString(),
  body('newPassword').isLength({ min: 8 }),
], ctrl.changePassword);
router.delete('/me', authenticate, ctrl.deleteAccount);

module.exports = router;
