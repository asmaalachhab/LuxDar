'use strict';

const router = require('express').Router();
const { authenticate, requireRole } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/admin.controller');

router.use(authenticate, requireRole('admin'));

router.get('/stats',                ctrl.stats);
router.get('/users',                ctrl.users);
router.post('/users/:id/toggle',    ctrl.toggleUserActive);
router.get('/properties/pending',   ctrl.pendingProperties);
router.post('/properties/:id/validate', ctrl.validateProperty);
router.get('/reports',              ctrl.reports);
router.post('/reports/:id/resolve', ctrl.resolveReport);
router.get('/heatmap',              ctrl.heatmap);

module.exports = router;
