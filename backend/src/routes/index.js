'use strict';

const router = require('express').Router();

const authRoutes = require('./auth.routes');
const userRoutes = require('./user.routes');
const propertyRoutes = require('./property.routes');
const cityRoutes = require('./city.routes');
const bookingRoutes = require('./booking.routes');
const visitRoutes = require('./visit.routes');
const poiRoutes = require('./poi.routes');
const searchRoutes = require('./search.routes');
const favoriteRoutes = require('./favorite.routes');
const reviewRoutes = require('./review.routes');
const agentRoutes = require('./agent.routes');
const adminRoutes = require('./admin.routes');
const messageRoutes = require('./message.routes');
const paymentRoutes = require('./payment.routes');
const documentRoutes = require('./document.routes');
const contractRoutes = require('./contract.routes');
const notificationRoutes = require('./notification.routes');
const aiRoutes = require('./ai.routes');
const analyticsRoutes = require('./analytics.routes');

router.get('/health', (req, res) => res.json({ status: 'ok', time: new Date().toISOString() }));

router.use('/auth', authRoutes);
router.use('/users', userRoutes);
router.use('/properties', propertyRoutes);
router.use('/cities', cityRoutes);
router.use('/bookings', bookingRoutes);
router.use('/visits', visitRoutes);
router.use('/poi', poiRoutes);
router.use('/search', searchRoutes);
router.use('/favorites', favoriteRoutes);
router.use('/reviews', reviewRoutes);
router.use('/agent', agentRoutes);
router.use('/admin', adminRoutes);
router.use('/messages', messageRoutes);
router.use('/payments', paymentRoutes);
router.use('/documents', documentRoutes);
router.use('/contracts', contractRoutes);
router.use('/notifications', notificationRoutes);
router.use('/ai', aiRoutes);
router.use('/analytics', analyticsRoutes);

module.exports = router;
