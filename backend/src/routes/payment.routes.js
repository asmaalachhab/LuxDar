'use strict';

const router = require('express').Router();
const { authenticate } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/payment.controller');

// Stripe webhook en mode simple JSON. En production, utiliser express.raw + STRIPE_WEBHOOK_SECRET.
router.post('/stripe/webhook', ctrl.stripeWebhook);

router.use(authenticate);

router.post('/intent',  ctrl.createIntent);
router.post('/confirm', ctrl.confirm);
router.get('/me',       ctrl.mine);
router.get('/invoices', ctrl.invoices);
router.get('/:paymentId/receipt', ctrl.receipt);

module.exports = router;
