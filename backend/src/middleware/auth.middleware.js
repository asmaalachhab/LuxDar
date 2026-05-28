'use strict';

const jwt = require('jsonwebtoken');
const env = require('../config/env');
const { HttpError } = require('./error.middleware');

const authenticate = (req, res, next) => {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) return next(new HttpError(401, 'Token manquant'));
  try {
    req.user = jwt.verify(token, env.jwt.secret);
    return next();
  } catch (e) {
    return next(new HttpError(401, 'Token invalide ou expiré'));
  }
};

const requireRole = (...roles) => (req, res, next) => {
  if (!req.user) return next(new HttpError(401, 'Non authentifié'));
  if (!roles.includes(req.user.role)) return next(new HttpError(403, 'Accès refusé'));
  return next();
};

module.exports = { authenticate, requireRole };
