'use strict';

const router = require('express').Router();
const { authenticate } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/search.controller');

router.get('/autocomplete',         ctrl.autocomplete);
router.get('/history',  authenticate, ctrl.history);
router.post('/history', authenticate, ctrl.add);
router.delete('/history', authenticate, ctrl.clear);

module.exports = router;
