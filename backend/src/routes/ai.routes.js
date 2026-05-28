'use strict';

const router = require('express').Router();
const ctrl = require('../controllers/ai.controller');
const { authenticate, requireRole } = require('../middleware/auth.middleware');

router.post('/chat', authenticate, ctrl.chat);
router.get('/recommendations', authenticate, ctrl.recommendations);
router.post('/leads', authenticate, ctrl.createLead);
router.get('/leads', authenticate, ctrl.myLeads);
router.patch('/leads/:id/assign', authenticate, requireRole('admin','agent'), ctrl.assignLead);

module.exports = router;
