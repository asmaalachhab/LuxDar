'use strict';

const router = require('express').Router();
const { authenticate } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/contract.controller');

router.get('/verify/:code', ctrl.verify);

router.use(authenticate);

router.get('/mine', ctrl.mine);
router.post('/booking',      ctrl.signBooking);
router.post('/long-rental',  ctrl.signLongRental);

module.exports = router;
