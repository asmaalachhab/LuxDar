'use strict';

const fs = require('fs');
const path = require('path');
const { query } = require('../config/database');

const ensureDir = (p) => { if (!fs.existsSync(p)) fs.mkdirSync(p, { recursive: true }); };

const nextNumber = async () => {
  const y = new Date().getFullYear();
  const r = await query(
    `SELECT COUNT(*) AS n FROM invoices WHERE number LIKE 'LUX-' || $1 || '-%'`, [y]);
  const seq = (parseInt(r.rows[0].n, 10) || 0) + 1;
  return `LUX-${y}-${String(seq).padStart(5, '0')}`;
};

// Generation PDF minimaliste sans dependance externe (format PDF 1.4 brut)
const buildPdf = ({ number, dateStr, amount, currency, client, item }) => {
  const esc = (s) => String(s).replace(/[\\()]/g, (m) => '\\' + m);
  const lines = [
    '1 0 0 1 60 760 Tm',
    '/F1 22 Tf',
    `(LuxDar) Tj`,
    '0 -8 Td /F1 10 Tf',
    `(Plateforme immobiliere de luxe au Maroc) Tj`,
    '0 -40 Td /F1 14 Tf',
    `(Facture ${esc(number)}) Tj`,
    '0 -22 Td /F1 10 Tf',
    `(Date : ${esc(dateStr)}) Tj`,
    '0 -16 Td',
    `(Client : ${esc(client)}) Tj`,
    '0 -40 Td /F1 12 Tf',
    `(Designation) Tj 300 0 Td (Montant) Tj -300 0 Td`,
    '0 -8 Td (------------------------------------------------------------) Tj',
    '0 -20 Td /F1 11 Tf',
    `(${esc(item)}) Tj 300 0 Td (${esc(amount.toFixed(2))} ${esc(currency)}) Tj -300 0 Td`,
    '0 -28 Td (------------------------------------------------------------) Tj',
    '0 -22 Td /F1 13 Tf',
    `(Total TTC) Tj 300 0 Td (${esc(amount.toFixed(2))} ${esc(currency)}) Tj -300 0 Td`,
    '0 -60 Td /F1 9 Tf',
    '(Merci de votre confiance. www.luxdar.ma) Tj',
  ].join(' ');

  const stream = 'BT\n' + lines + '\nET';
  const objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Contents 4 0 R /Resources << /Font << /F1 5 0 R >> >> >>',
    `<< /Length ${Buffer.byteLength(stream)} >>\nstream\n${stream}\nendstream`,
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
  ];
  let out = '%PDF-1.4\n';
  const offsets = [0];
  objects.forEach((o, i) => {
    offsets.push(Buffer.byteLength(out));
    out += `${i + 1} 0 obj\n${o}\nendobj\n`;
  });
  const xrefStart = Buffer.byteLength(out);
  out += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  for (let i = 1; i <= objects.length; i++) {
    out += `${String(offsets[i]).padStart(10, '0')} 00000 n \n`;
  }
  out += `trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n${xrefStart}\n%%EOF`;
  return Buffer.from(out, 'binary');
};

async function generate({ paymentId, userId, bookingId, amount, currency, clientName, item }) {
  const number = await nextNumber();
  const date = new Date();
  const dir = path.resolve(__dirname, '../../uploads/invoices');
  ensureDir(dir);
  const file = path.join(dir, `${number}.pdf`);
  const pdf = buildPdf({
    number, dateStr: date.toISOString().slice(0, 10),
    amount, currency, client: clientName, item,
  });
  fs.writeFileSync(file, pdf);
  const pdfUrl = `/uploads/invoices/${number}.pdf`;
  const r = await query(
    `INSERT INTO invoices(payment_id, user_id, booking_id, number, amount, currency, pdf_url)
     VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING *`,
    [paymentId, userId, bookingId, number, amount, currency, pdfUrl],
  );
  return r.rows[0];
}

async function findByPayment(paymentId) {
  const r = await query('SELECT * FROM invoices WHERE payment_id=$1 ORDER BY issued_at DESC LIMIT 1', [paymentId]);
  return r.rows[0] || null;
}

async function generateForPayment(db, paymentId) {
  const existing = await db.query('SELECT * FROM invoices WHERE payment_id=$1 ORDER BY issued_at DESC LIMIT 1', [paymentId]);
  if (existing.rows[0]) return existing.rows[0];

  const r = await db.query(`
    SELECT p.id AS payment_id, p.user_id, p.booking_id, p.amount, p.currency,
           u.first_name, u.last_name, u.email,
           pr.title AS property_title, b.check_in, b.check_out
    FROM payments p
    JOIN users u ON u.id=p.user_id
    LEFT JOIN bookings b ON b.id=p.booking_id
    LEFT JOIN properties pr ON pr.id=b.property_id
    WHERE p.id=$1`, [paymentId]);
  const row = r.rows[0];
  if (!row) throw new Error('Paiement introuvable pour facture');
  const clientName = (`${row.first_name || ''} ${row.last_name || ''}`).trim() || row.email;
  const item = row.property_title
    ? `Reservation LuxDar - ${row.property_title}`
    : 'Reservation LuxDar';
  const number = await nextNumber();
  const date = new Date();
  const dir = path.resolve(__dirname, '../../uploads/invoices');
  ensureDir(dir);
  const file = path.join(dir, `${number}.pdf`);
  const pdf = buildPdf({
    number,
    dateStr: date.toISOString().slice(0, 10),
    amount: Number(row.amount),
    currency: row.currency,
    client: clientName,
    item,
  });
  fs.writeFileSync(file, pdf);
  const pdfUrl = `/uploads/invoices/${number}.pdf`;
  const inv = await db.query(
    `INSERT INTO invoices(payment_id, user_id, booking_id, number, amount, currency, pdf_url)
     VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING *`,
    [row.payment_id, row.user_id, row.booking_id, number, row.amount, row.currency, pdfUrl],
  );
  return inv.rows[0];
}

module.exports = { generate, generateForPayment, findByPayment };
