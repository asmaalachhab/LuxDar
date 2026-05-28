'use strict';

const fs = require('fs');
const path = require('path');
const multer = require('multer');
const { query } = require('../config/database');
const { HttpError } = require('../middleware/error.middleware');

const UPLOAD_DIR = path.resolve(__dirname, '../../uploads/documents');
if (!fs.existsSync(UPLOAD_DIR)) fs.mkdirSync(UPLOAD_DIR, { recursive: true });

const storage = multer.diskStorage({
  destination: (req, file, cb) => cb(null, UPLOAD_DIR),
  filename: (req, file, cb) => {
    const ext = path.extname(file.originalname || '').slice(0, 10);
    const safe = (req.user.sub || 'u') + '_' + Date.now() + '_' + Math.random().toString(36).slice(2, 7) + ext;
    cb(null, safe);
  },
});

exports.upload = multer({
  storage,
  limits: { fileSize: 10 * 1024 * 1024 },
  fileFilter: (req, file, cb) => {
    const ok = /^(image\/(jpeg|png|webp)|application\/pdf)$/.test(file.mimetype);
    cb(ok ? null : new HttpError(400, 'Type non supporte (JPEG, PNG, WEBP, PDF)'), ok);
  },
}).single('file');

// POST /documents — upload + insert metadata
exports.create = async (req, res, next) => {
  try {
    if (!req.file) throw new HttpError(400, 'Fichier requis');
    const { kind, relatedType, relatedId } = req.body;
    const allowed = ['cin', 'passport', 'income', 'title', 'contract', 'signature', 'other'];
    if (!allowed.includes(kind)) throw new HttpError(400, 'kind invalide');
    const url = '/uploads/documents/' + req.file.filename;
    const r = await query(
      `INSERT INTO documents(owner_id, related_type, related_id, kind, url, status, metadata)
       VALUES ($1,$2,$3,$4,$5,'pending',$6::jsonb) RETURNING *`,
      [req.user.sub, relatedType || 'user', relatedId || null, kind, url, JSON.stringify({ originalName: req.file.originalname, mimeType: req.file.mimetype, size: req.file.size })],
    );
    res.status(201).json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.mine = async (req, res, next) => {
  try {
    const r = await query(
      `SELECT * FROM documents WHERE owner_id=$1 ORDER BY created_at DESC LIMIT 100`,
      [req.user.sub],
    );
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.remove = async (req, res, next) => {
  try {
    const d = await query(`SELECT * FROM documents WHERE id=$1 AND owner_id=$2`,
      [req.params.id, req.user.sub]);
    if (!d.rows.length) throw new HttpError(404, 'Document introuvable');
    // Tente de supprimer le fichier physique
    try {
      const file = path.join(UPLOAD_DIR, path.basename(d.rows[0].url));
      if (fs.existsSync(file)) fs.unlinkSync(file);
    } catch (_) {}
    await query(`DELETE FROM documents WHERE id=$1`, [req.params.id]);
    res.json({ ok: true });
  } catch (e) { next(e); }
};

exports.submitKyc = async (req, res, next) => {
  try {
    const docs = await query(
      `SELECT kind FROM documents WHERE owner_id=$1 AND kind IN ('cin','passport')`,
      [req.user.sub],
    );
    if (!docs.rows.length) throw new HttpError(400, 'Ajoutez au moins une CIN ou un passeport avant de soumettre le KYC');
    await query(
      `UPDATE documents SET status='submitted' WHERE owner_id=$1 AND kind IN ('cin','passport','income') AND status='pending'`,
      [req.user.sub],
    );
    const r = await query(
      `INSERT INTO kyc_requests(user_id, status, note)
       VALUES ($1,'submitted',$2) RETURNING *`,
      [req.user.sub, req.body.note || null],
    );
    res.status(201).json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

// Statut KYC : on regarde s'il a un CIN ou passeport
exports.kycStatus = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT
        EXISTS(SELECT 1 FROM documents WHERE owner_id=$1 AND kind IN ('cin','passport')) AS id_doc,
        EXISTS(SELECT 1 FROM documents WHERE owner_id=$1 AND kind='cin') AS cin_doc,
        EXISTS(SELECT 1 FROM documents WHERE owner_id=$1 AND kind='passport') AS passport_doc,
        EXISTS(SELECT 1 FROM documents WHERE owner_id=$1 AND kind='income') AS income_doc,
        COALESCE((SELECT status FROM kyc_requests WHERE user_id=$1 ORDER BY submitted_at DESC LIMIT 1), 'draft') AS kyc_status,
        u.kyc_verified, u.first_name, u.last_name
      FROM users u WHERE u.id=$1`, [req.user.sub]);
    const row = r.rows[0];
    const complete = row && row.id_doc;
    if (complete && row && !row.kyc_verified) {
      // Auto-validation simulee
      await query('UPDATE users SET kyc_verified=TRUE WHERE id=$1', [req.user.sub]);
    }
    res.json({ data: {
      idDoc: row.id_doc, cinDoc: row.cin_doc, passportDoc: row.passport_doc, incomeDoc: row.income_doc,
      status: row.kyc_status, verified: row.kyc_verified || complete,
    }});
  } catch (e) { next(e); }
};
