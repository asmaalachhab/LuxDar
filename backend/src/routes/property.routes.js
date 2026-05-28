'use strict';

const router = require('express').Router();
const ctrl = require('../controllers/property.controller');

router.get('/',           ctrl.list);
router.get('/featured',   ctrl.featured);
router.get('/popular',    ctrl.popular);
router.get('/recent',     ctrl.recent);
router.get('/:id',        ctrl.detail);

module.exports = router;
