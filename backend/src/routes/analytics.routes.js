'use strict';

const router = require('express').Router();
const { authenticate, requireRole } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/analytics.controller');

router.use(authenticate);
router.post('/properties/:propertyId/view', ctrl.trackPropertyView);
router.get('/overview', requireRole('admin', 'agent', 'owner'), ctrl.overview);
router.get('/trends', requireRole('admin', 'agent', 'owner'), ctrl.trends);
router.get('/heatmap', requireRole('admin', 'agent', 'owner'), ctrl.heatmap);
router.get('/top-properties', requireRole('admin', 'agent', 'owner'), ctrl.topProperties);
router.get('/cities', requireRole('admin', 'agent', 'owner'), ctrl.cityStats);
router.get('/dashboard', requireRole('admin', 'agent', 'owner'), ctrl.dashboard);

module.exports = router;
