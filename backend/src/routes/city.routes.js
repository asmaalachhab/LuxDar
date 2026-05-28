'use strict';

const router = require('express').Router();
const ctrl = require('../controllers/city.controller');

router.get('/',        ctrl.list);
router.get('/popular', ctrl.popular);

module.exports = router;
