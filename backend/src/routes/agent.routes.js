'use strict';

const router = require('express').Router();
const { authenticate, requireRole } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/agent.controller');

router.use(authenticate, requireRole('agent', 'owner', 'admin'));

router.get('/properties',            ctrl.myProperties);
router.post('/properties',           ctrl.createProperty);
router.put('/properties/:id',        ctrl.updateProperty);
router.delete('/properties/:id',     ctrl.deleteProperty);

router.get('/stats',                 ctrl.stats);
router.get('/bookings',              ctrl.incomingBookings);
router.get('/visits',                ctrl.incomingVisits);
router.post('/bookings/:id/respond', ctrl.respondBooking);

module.exports = router;
