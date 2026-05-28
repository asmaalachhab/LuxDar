'use strict';

const router = require('express').Router();
const { authenticate } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/message.controller');

router.use(authenticate);

router.get('/threads',          ctrl.threads);
router.get('/:id',              ctrl.messages);
router.post('/open',            ctrl.openConversation);
router.post('/:id/send',        ctrl.send);

module.exports = router;
