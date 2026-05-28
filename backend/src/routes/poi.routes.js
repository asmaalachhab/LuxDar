'use strict';

const router = require('express').Router();
const ctrl = require('../controllers/poi.controller');

router.get('/nearby',           ctrl.nearby);
router.get('/property/:id',     ctrl.nearProperty);

module.exports = router;
