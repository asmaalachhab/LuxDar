'use strict';

const router = require('express').Router();
const { authenticate } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/visit.controller');

router.use(authenticate);
router.post('/', ctrl.create);
router.get('/me', ctrl.mine);
router.get('/agent/appointments', ctrl.agentAppointments);
router.post('/:id/cancel', ctrl.cancel);

module.exports = router;
