'use strict';

const router = require('express').Router();
const { authenticate } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/review.controller');

router.get('/mine', authenticate, ctrl.mine);
router.get('/can-review/:propertyId', authenticate, ctrl.canReview);
router.get('/property/:id', ctrl.byProperty);
router.post('/',            authenticate, ctrl.create);
router.put('/:id/reply',    authenticate, ctrl.reply);
router.delete('/:id',       authenticate, ctrl.remove);

module.exports = router;
