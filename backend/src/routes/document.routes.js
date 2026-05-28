'use strict';

const router = require('express').Router();
const { authenticate } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/document.controller');

router.use(authenticate);

router.get('/',           ctrl.mine);
router.get('/kyc/status', ctrl.kycStatus);
router.post('/kyc/submit', ctrl.submitKyc);
router.post('/', ctrl.upload, ctrl.create);
router.delete('/:id',     ctrl.remove);

module.exports = router;
