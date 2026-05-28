'use strict';

class HttpError extends Error {
  constructor(status, message, details) {
    super(message);
    this.status = status;
    this.details = details;
  }
}

const notFoundHandler = (req, res) => {
  res.status(404).json({ error: 'NotFound', message: `Route ${req.method} ${req.originalUrl} introuvable` });
};

// eslint-disable-next-line no-unused-vars
const errorHandler = (err, req, res, next) => {
  const status = err.status || 500;
  if (status >= 500) {
    // eslint-disable-next-line no-console
    console.error('[error]', err);
  }
  res.status(status).json({
    error: err.name || 'Error',
    message: err.message || 'Erreur serveur',
    details: err.details,
  });
};

module.exports = { HttpError, notFoundHandler, errorHandler };
