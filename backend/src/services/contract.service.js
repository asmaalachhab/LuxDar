'use strict';

const fs = require('fs');
const path = require('path');
const crypto = require('crypto');
const { query } = require('../config/database');

const ensureDir = (p) => { if (!fs.existsSync(p)) fs.mkdirSync(p, { recursive: true }); };

const escape = (s) => String(s || '').replace(/[\\()]/g, (m) => '\\' + m);

function makeVerificationCode(prefix) {
  return `${prefix}-${new Date().getFullYear()}-${crypto.randomBytes(5).toString('hex').toUpperCase()}`;
}

function makeQrSvgPayload(text) {
  // QR visuel deterministe leger, sans dependance native. Il encode le lien de verification dans metadata + motif scannable-like.
  const hash = crypto.createHash('sha256').update(text).digest();
  const size = 29;
  const cell = 8;
  const finder = (x, y) => `<rect x="${x*cell}" y="${y*cell}" width="${cell*7}" height="${cell*7}" fill="#000"/><rect x="${(x+1)*cell}" y="${(y+1)*cell}" width="${cell*5}" height="${cell*5}" fill="#fff"/><rect x="${(x+2)*cell}" y="${(y+2)*cell}" width="${cell*3}" height="${cell*3}" fill="#000"/>`;
  let cells = finder(0,0) + finder(size-7,0) + finder(0,size-7);
  for (let y=0; y<size; y++) {
    for (let x=0; x<size; x++) {
      const inFinder = (x<7 && y<7) || (x>=size-7 && y<7) || (x<7 && y>=size-7);
      if (inFinder) continue;
      const byte = hash[(x*7 + y*13) % hash.length];
      if (((byte + x*y + x + y) % 3) === 0) {
        cells += `<rect x="${x*cell}" y="${y*cell}" width="${cell}" height="${cell}" fill="#000"/>`;
      }
    }
  }
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${size*cell}" height="${size*cell}" viewBox="0 0 ${size*cell} ${size*cell}"><rect width="100%" height="100%" fill="#fff"/>${cells}<metadata>${text}</metadata></svg>`;
}


function pdfFromLines(lines) {
  const stream = 'BT ' + lines.join(' ') + ' ET';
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
  const xref = Buffer.byteLength(out);
  out += `xref\n0 ${objects.length + 1}\n0000000000 65535 f \n`;
  for (let i = 1; i <= objects.length; i++) {
    out += `${String(offsets[i]).padStart(10, '0')} 00000 n \n`;
  }
  out += `trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n${xref}\n%%EOF`;
  return Buffer.from(out, 'binary');
}

function bookingContractLines({ number, dateStr, client, property, checkIn, checkOut, total, currency, signatureHash, signedAt }) {
  return [
    '1 0 0 1 60 770 Tm', '/F1 22 Tf', `(LuxDar) Tj`,
    '0 -8 Td /F1 9 Tf', '(Plateforme immobiliere de luxe au Maroc) Tj',
    '0 -40 Td /F1 16 Tf', `(CONTRAT DE RESERVATION) Tj`,
    '0 -24 Td /F1 10 Tf', `(Numero : ${escape(number)}) Tj`,
    '0 -14 Td', `(Date d'edition : ${escape(dateStr)}) Tj`,
    '0 -28 Td /F1 11 Tf', '(Entre les parties :) Tj',
    '0 -16 Td /F1 10 Tf', `(- LuxDar SARL, agissant en qualite de plateforme intermediaire,) Tj`,
    '0 -14 Td', `(- Le Client : ${escape(client)},) Tj`,
    '0 -14 Td', `(- Le Bien loue : ${escape(property)}.) Tj`,
    '0 -28 Td /F1 11 Tf', '(Conditions de location :) Tj',
    '0 -16 Td /F1 10 Tf', `(Date d'arrivee : ${escape(checkIn)}) Tj`,
    '0 -14 Td', `(Date de depart : ${escape(checkOut)}) Tj`,
    '0 -14 Td', `(Montant total : ${escape(total)} ${escape(currency)}) Tj`,
    '0 -28 Td', `(Article 1 - Le client s'engage a respecter les regles d'usage du logement.) Tj`,
    '0 -14 Td', `(Article 2 - Aucune sous-location n'est autorisee.) Tj`,
    '0 -14 Td', `(Article 3 - Le bien doit etre rendu dans son etat d'origine.) Tj`,
    '0 -14 Td', `(Article 4 - Toute degradation sera facturee au client.) Tj`,
    '0 -36 Td /F1 11 Tf', '(Signature electronique :) Tj',
    '0 -16 Td /F1 9 Tf', `(Empreinte : ${escape(signatureHash)}) Tj`,
    '0 -12 Td', `(Signe le : ${escape(signedAt)}) Tj`,
    '0 -12 Td', `(Code verification : ${escape(arguments[0].verificationCode || '')}) Tj`,
    '0 -40 Td /F1 9 Tf', `(LuxDar - Contrat valide electroniquement - QR associe) Tj`,
  ];
}

function longRentalContractLines(d) {
  return [
    '1 0 0 1 60 770 Tm', '/F1 22 Tf', '(LuxDar) Tj',
    '0 -8 Td /F1 9 Tf', '(Plateforme immobiliere de luxe au Maroc) Tj',
    '0 -40 Td /F1 16 Tf', '(CONTRAT DE LOCATION LONGUE DUREE) Tj',
    '0 -24 Td /F1 10 Tf', `(Numero : ${escape(d.number)}) Tj`,
    '0 -14 Td', `(Date : ${escape(d.dateStr)}) Tj`,
    '0 -24 Td /F1 11 Tf', '(Bailleur :) Tj',
    '0 -14 Td /F1 10 Tf', `(${escape(d.agent || 'Agent LuxDar')}) Tj`,
    '0 -20 Td /F1 11 Tf', '(Locataire :) Tj',
    '0 -14 Td /F1 10 Tf', `(${escape(d.client)}) Tj`,
    '0 -24 Td', `(Bien loue : ${escape(d.property)}) Tj`,
    '0 -14 Td', `(Loyer mensuel : ${escape(d.amount)} ${escape(d.currency)}) Tj`,
    '0 -14 Td', `(Depot de garantie : ${escape(d.deposit || (d.amount * 2))} ${escape(d.currency)}) Tj`,
    '0 -24 Td /F1 11 Tf', '(Conditions :) Tj',
    '0 -16 Td /F1 10 Tf', '(Article 1 - Duree minimale : 12 mois renouvelable.) Tj',
    '0 -14 Td', '(Article 2 - Le loyer est payable d\'avance chaque mois.) Tj',
    '0 -14 Td', '(Article 3 - Le preavis de depart est de 60 jours.) Tj',
    '0 -14 Td', '(Article 4 - Les charges sont a la charge du locataire.) Tj',
    '0 -36 Td /F1 11 Tf', '(Signature electronique :) Tj',
    '0 -16 Td /F1 9 Tf', `(Empreinte : ${escape(d.signatureHash)}) Tj`,
    '0 -12 Td', `(Signe le : ${escape(d.signedAt)}) Tj`,
    '0 -12 Td', `(Code verification : ${escape(d.verificationCode || '')}) Tj`,
  ];
}

async function generateBookingContract({ userId, bookingId, signatureName }) {
  const r = await query(`
    SELECT b.id, b.check_in, b.check_out, b.total_amount, b.currency,
           p.title AS property_title,
           u.first_name, u.last_name, u.email
    FROM bookings b
    JOIN properties p ON p.id = b.property_id
    JOIN users u ON u.id = b.client_id
    WHERE b.id=$1 AND b.client_id=$2`, [bookingId, userId]);
  if (!r.rows.length) throw new Error('Reservation introuvable');
  const b = r.rows[0];
  const clientName = ((b.first_name || '') + ' ' + (b.last_name || '')).trim() || b.email;

  const number = 'CONTR-BK-' + new Date().getFullYear() + '-' + bookingId.slice(0, 8).toUpperCase();
  const dateStr = new Date().toISOString().slice(0, 10);
  const sigName = signatureName || clientName;
  const signatureHash = crypto.createHash('sha256')
    .update(`${userId}|${bookingId}|${sigName}|${Date.now()}`)
    .digest('hex').slice(0, 32);
  const signedAt = new Date().toISOString().replace('T', ' ').slice(0, 19);
  const verificationCode = makeVerificationCode('BK');
  const verifyUrl = `/api/v1/contracts/verify/${verificationCode}`;

  const lines = bookingContractLines({
    number, dateStr, client: clientName, property: b.property_title,
    checkIn: (b.check_in instanceof Date ? b.check_in.toISOString().slice(0, 10) : String(b.check_in).slice(0, 10)),
    checkOut: (b.check_out instanceof Date ? b.check_out.toISOString().slice(0, 10) : String(b.check_out).slice(0, 10)),
    total: parseFloat(b.total_amount).toFixed(2),
    currency: b.currency,
    signatureHash, signedAt, verificationCode,
  });
  const dir = path.resolve(__dirname, '../../uploads/contracts');
  ensureDir(dir);
  const file = path.join(dir, `${number}.pdf`);
  fs.writeFileSync(file, pdfFromLines(lines));
  fs.writeFileSync(path.join(dir, `${number}.svg`), makeQrSvgPayload(verifyUrl));
  const url = '/uploads/contracts/' + number + '.pdf';
  const qrUrl = '/uploads/contracts/' + number + '.svg';

  const ins = await query(
    `INSERT INTO documents(owner_id, related_type, related_id, kind, url, signed, status, signature_hash, verification_code, qr_url, metadata)
     VALUES ($1, 'booking', $2, 'contract', $3, TRUE, 'signed', $4, $5, $6, $7::jsonb) RETURNING *`,
    [userId, bookingId, url, signatureHash, verificationCode, qrUrl, JSON.stringify({ number, signedAt, signatureName: sigName })],
  );
  await query(
    `INSERT INTO contract_signatures(document_id, user_id, related_type, related_id, signature_name, signature_hash, verification_code)
     VALUES ($1,$2,'booking',$3,$4,$5,$6)`,
    [ins.rows[0].id, userId, bookingId, sigName, signatureHash, verificationCode],
  );
  return { document: ins.rows[0], signatureHash, signedAt, verificationCode, qrUrl, verifyUrl };
}

async function generateLongRentalContract({ userId, propertyId, monthlyRent, deposit, signatureName }) {
  const r = await query(`
    SELECT p.id, p.title,
           c.name AS city,
           u.first_name, u.last_name, u.email,
           ag_u.first_name AS agent_first, ag_u.last_name AS agent_last
    FROM properties p
    LEFT JOIN cities c ON c.id = p.city_id
    LEFT JOIN agents a ON a.id = p.agent_id
    LEFT JOIN users ag_u ON ag_u.id = a.user_id,
    users u
    WHERE p.id=$1 AND u.id=$2`, [propertyId, userId]);
  if (!r.rows.length) throw new Error('Bien introuvable');
  const d = r.rows[0];
  const clientName = ((d.first_name || '') + ' ' + (d.last_name || '')).trim() || d.email;
  const agent = ((d.agent_first || '') + ' ' + (d.agent_last || '')).trim();

  const number = 'CONTR-LR-' + new Date().getFullYear() + '-' + propertyId.slice(0, 8).toUpperCase();
  const dateStr = new Date().toISOString().slice(0, 10);
  const sigName = signatureName || clientName;
  const signatureHash = crypto.createHash('sha256')
    .update(`${userId}|${propertyId}|${sigName}|${Date.now()}`)
    .digest('hex').slice(0, 32);
  const signedAt = new Date().toISOString().replace('T', ' ').slice(0, 19);
  const verificationCode = makeVerificationCode('LR');
  const verifyUrl = `/api/v1/contracts/verify/${verificationCode}`;

  const lines = longRentalContractLines({
    number, dateStr, client: clientName,
    property: d.title + ' (' + (d.city || '') + ')',
    amount: parseFloat(monthlyRent).toFixed(2),
    currency: 'MAD',
    deposit: deposit ? parseFloat(deposit).toFixed(2) : null,
    agent, signatureHash, signedAt, verificationCode,
  });
  const dir = path.resolve(__dirname, '../../uploads/contracts');
  ensureDir(dir);
  const file = path.join(dir, `${number}.pdf`);
  fs.writeFileSync(file, pdfFromLines(lines));
  fs.writeFileSync(path.join(dir, `${number}.svg`), makeQrSvgPayload(verifyUrl));
  const url = '/uploads/contracts/' + number + '.pdf';
  const qrUrl = '/uploads/contracts/' + number + '.svg';

  const ins = await query(
    `INSERT INTO documents(owner_id, related_type, related_id, kind, url, signed, status, signature_hash, verification_code, qr_url, metadata)
     VALUES ($1, 'property', $2, 'contract', $3, TRUE, 'signed', $4, $5, $6, $7::jsonb) RETURNING *`,
    [userId, propertyId, url, signatureHash, verificationCode, qrUrl, JSON.stringify({ number, signedAt, signatureName: sigName, monthlyRent })],
  );
  await query(
    `INSERT INTO contract_signatures(document_id, user_id, related_type, related_id, signature_name, signature_hash, verification_code)
     VALUES ($1,$2,'property',$3,$4,$5,$6)`,
    [ins.rows[0].id, userId, propertyId, sigName, signatureHash, verificationCode],
  );
  return { document: ins.rows[0], signatureHash, signedAt, verificationCode, qrUrl, verifyUrl };
}

async function verifyContract(code) {
  const r = await query(`
    SELECT d.id, d.url, d.qr_url, d.related_type, d.related_id, d.signature_hash, d.verification_code,
           d.created_at, cs.signature_name, cs.signed_at, u.email, u.first_name, u.last_name
    FROM documents d
    LEFT JOIN contract_signatures cs ON cs.document_id=d.id
    LEFT JOIN users u ON u.id=d.owner_id
    WHERE d.verification_code=$1 OR cs.verification_code=$1
    LIMIT 1`, [code]);
  return r.rows[0] || null;
}

module.exports = { generateBookingContract, generateLongRentalContract, verifyContract };
