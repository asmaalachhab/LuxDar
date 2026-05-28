'use strict';

const router = require('express').Router();
const { authenticate } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/booking.controller');

router.get('/properties/:id/calendar', ctrl.calendar);
router.get('/properties/:id/availability', ctrl.availability);
router.post('/properties/:id/quote', ctrl.quote);
router.post('/properties/:id/book', authenticate, ctrl.create);
router.get('/me', authenticate, ctrl.mine);
router.post('/:id/cancel', authenticate, ctrl.cancel);

module.exports = router;
