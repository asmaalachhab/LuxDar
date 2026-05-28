'use strict';

const router = require('express').Router();
const { authenticate } = require('../middleware/auth.middleware');
const ctrl = require('../controllers/favorite.controller');

router.use(authenticate);

router.get('/',           ctrl.mine);
router.get('/ids',        ctrl.ids);
router.post('/toggle',    ctrl.toggle);
router.post('/move',      ctrl.moveToList);
router.put('/',          ctrl.updateFavorite);
router.delete('/:propertyId', ctrl.remove);

router.get('/lists',      ctrl.lists);
router.post('/lists',     ctrl.createList);
router.put('/lists/:id',  ctrl.renameList);
router.delete('/lists/:id', ctrl.deleteList);

module.exports = router;
