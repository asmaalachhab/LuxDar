'use strict';

const contract = require('../services/contract.service');
const { HttpError } = require('../middleware/error.middleware');

exports.signBooking = async (req, res, next) => {
  try {
    const { bookingId, signatureName } = req.body;
    if (!bookingId) throw new HttpError(400, 'bookingId requis');
    const out = await contract.generateBookingContract({
      userId: req.user.sub, bookingId, signatureName,
    });
    res.status(201).json({ data: out });
  } catch (e) { next(new HttpError(400, e.message || 'Erreur')); }
};

exports.verify = async (req, res, next) => {
  try {
    const row = await contract.verifyContract(req.params.code);
    if (!row) throw new HttpError(404, 'Contrat introuvable ou code invalide');
    res.json({ data: {
      valid: true,
      code: row.verification_code,
      documentUrl: row.url,
      qrUrl: row.qr_url,
      relatedType: row.related_type,
      relatedId: row.related_id,
      signatureHash: row.signature_hash,
      signatureName: row.signature_name,
      signedAt: row.signed_at,
      client: `${row.first_name || ''} ${row.last_name || ''}`.trim() || row.email,
    }});
  } catch (e) { next(e); }
};

exports.mine = async (req, res, next) => {
  try {
    const { query } = require('../config/database');
    const r = await query(
      `SELECT id, related_type, related_id, kind, url, qr_url, signed, status, signature_hash, verification_code, created_at
       FROM documents
       WHERE owner_id=$1 AND kind='contract'
       ORDER BY created_at DESC LIMIT 50`,
      [req.user.sub],
    );
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.signLongRental = async (req, res, next) => {
  try {
    const { propertyId, monthlyRent, deposit, signatureName } = req.body;
    if (!propertyId || !monthlyRent) throw new HttpError(400, 'propertyId et monthlyRent requis');
    const out = await contract.generateLongRentalContract({
      userId: req.user.sub, propertyId, monthlyRent, deposit, signatureName,
    });
    res.status(201).json({ data: out });
  } catch (e) { next(new HttpError(400, e.message || 'Erreur')); }
};
