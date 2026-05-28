'use strict';

const { query, transaction } = require('../config/database');
const { HttpError } = require('../middleware/error.middleware');
const invoiceService = require('../services/invoice.service');
const stripeService = require('../services/stripe.service');

const normalizeProvider = (provider) => {
  const p = String(provider || 'stripe').toLowerCase();
  if (['stripe', 'card', 'apple_pay', 'google_pay'].includes(p)) return p === 'card' ? 'stripe' : p;
  return 'stripe';
};

async function bookingForUser(bookingId, userId) {
  const r = await query(
    `SELECT b.*, pr.title AS property_title
     FROM bookings b
     LEFT JOIN properties pr ON pr.id=b.property_id
     WHERE b.id=$1 AND b.client_id=$2`,
    [bookingId, userId],
  );
  return r.rows[0];
}

exports.createIntent = async (req, res, next) => {
  try {
    const { bookingId, provider } = req.body;
    if (!bookingId) throw new HttpError(400, 'bookingId requis');

    const booking = await bookingForUser(bookingId, req.user.sub);
    if (!booking) throw new HttpError(404, 'Reservation introuvable');
    if (['cancelled', 'rejected'].includes(booking.status)) {
      throw new HttpError(409, 'Cette reservation ne peut pas etre payee');
    }

    const selectedProvider = normalizeProvider(provider);
    const amount = Number(booking.total_amount || 0);
    if (!amount || amount <= 0) throw new HttpError(400, 'Montant reservation invalide');

    const existing = await query(
      `SELECT * FROM payments
       WHERE booking_id=$1 AND user_id=$2 AND status IN ('pending','succeeded')
       ORDER BY created_at DESC LIMIT 1`,
      [bookingId, req.user.sub],
    );
    if (existing.rows[0]?.status === 'succeeded') {
      throw new HttpError(409, 'Reservation deja payee');
    }

    let stripeIntent = null;
    if (selectedProvider === 'stripe') {
      stripeIntent = await stripeService.createPaymentIntent({
        amount,
        currency: 'MAD',
        metadata: { bookingId, userId: req.user.sub, app: 'LuxDar' },
      });
    }

    const providerRef = stripeIntent?.id || `demo_pi_${Date.now()}`;
    const clientSecret = stripeIntent?.client_secret || `demo_secret_${providerRef}`;
    const row = existing.rows[0]
      ? await query(
          `UPDATE payments
           SET amount=$1, currency='MAD', provider=$2, provider_ref=$3, stripe_payment_intent_id=$3,
               stripe_client_secret=$4, status='pending'
           WHERE id=$5 RETURNING *`,
          [amount, selectedProvider, providerRef, clientSecret, existing.rows[0].id],
        )
      : await query(
          `INSERT INTO payments(booking_id, user_id, amount, currency, provider, provider_ref,
                                stripe_payment_intent_id, stripe_client_secret, status)
           VALUES ($1,$2,$3,'MAD',$4,$5,$5,$6,'pending') RETURNING *`,
          [bookingId, req.user.sub, amount, selectedProvider, providerRef, clientSecret],
        );

    const intent = row.rows[0];
    res.status(201).json({
      data: {
        id: intent.id,
        amount: intent.amount,
        currency: intent.currency,
        provider: intent.provider,
        providerRef: intent.provider_ref,
        stripeConfigured: stripeService.isConfigured(),
        clientSecret: intent.stripe_client_secret,
        publishableKey: process.env.STRIPE_PUBLISHABLE_KEY || null,
      },
    });
  } catch (e) { next(e); }
};

exports.confirm = async (req, res, next) => {
  try {
    const { paymentId, cardNumber, stripePaymentIntentId } = req.body;
    if (!paymentId) throw new HttpError(400, 'paymentId requis');

    const out = await transaction(async (c) => {
      const current = await c.query(
        `SELECT p.*, b.status AS booking_status
         FROM payments p
         LEFT JOIN bookings b ON b.id=p.booking_id
         WHERE p.id=$1 AND p.user_id=$2 FOR UPDATE`,
        [paymentId, req.user.sub],
      );
      if (!current.rows.length) throw new HttpError(404, 'Paiement introuvable');
      const p0 = current.rows[0];
      if (p0.status === 'succeeded') {
        const invoice = await invoiceService.findByPayment(p0.id);
        return { payment: p0, invoice };
      }

      let succeeded = true;
      let providerRef = stripePaymentIntentId || p0.provider_ref || `sim_${Date.now()}`;
      const fail = cardNumber && String(cardNumber).replace(/\s/g, '').endsWith('0000');

      if (p0.provider === 'stripe' && stripeService.isConfigured()) {
        const stripeIntent = await stripeService.retrievePaymentIntent(stripePaymentIntentId || p0.stripe_payment_intent_id);
        if (!stripeIntent) throw new HttpError(400, 'PaymentIntent Stripe introuvable');
        providerRef = stripeIntent.id;
        succeeded = stripeIntent.status === 'succeeded' || stripeIntent.status === 'requires_capture';
        if (!succeeded && stripeIntent.status !== 'processing') {
          throw new HttpError(402, `Paiement Stripe non confirme: ${stripeIntent.status}`);
        }
      } else if (fail) {
        succeeded = false;
      }

      const r = await c.query(
        `UPDATE payments
         SET status=$1, provider_ref=$2, stripe_payment_intent_id=COALESCE(stripe_payment_intent_id,$2), paid_at=CASE WHEN $1='succeeded' THEN now() ELSE paid_at END
         WHERE id=$3 RETURNING *`,
        [succeeded ? 'succeeded' : 'failed', providerRef, paymentId],
      );
      const p = r.rows[0];
      if (!succeeded) return { payment: p };

      const invoice = await invoiceService.generateForPayment(c, p.id);
      await c.query(`UPDATE bookings SET status='confirmed' WHERE id=$1 AND status IN ('pending','requested')`,
        [p.booking_id]);
      await c.query(`UPDATE payments SET invoice_url=$1 WHERE id=$2`, [invoice.pdf_url, p.id]);
      return { payment: { ...p, invoice_url: invoice.pdf_url }, invoice };
    });
    res.json({ data: out });
  } catch (e) { next(e); }
};

exports.mine = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT p.id, p.amount, p.currency, p.provider, p.provider_ref, p.status, p.invoice_url,
             p.paid_at, p.created_at,
             b.id AS booking_id, b.check_in, b.check_out,
             pr.title AS property_title,
             (SELECT url FROM property_images WHERE property_id=b.property_id AND is_cover LIMIT 1) AS cover_url
      FROM payments p
      LEFT JOIN bookings b   ON b.id = p.booking_id
      LEFT JOIN properties pr ON pr.id = b.property_id
      WHERE p.user_id = $1
      ORDER BY p.created_at DESC LIMIT 100`, [req.user.sub]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.invoices = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT i.id, i.number, i.amount, i.currency, i.pdf_url, i.issued_at,
             p.title AS property_title,
             (SELECT url FROM property_images WHERE property_id=b.property_id AND is_cover LIMIT 1) AS cover_url
      FROM invoices i
      LEFT JOIN bookings b ON b.id = i.booking_id
      LEFT JOIN properties p ON p.id = b.property_id
      WHERE i.user_id=$1 ORDER BY i.issued_at DESC LIMIT 100`, [req.user.sub]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.receipt = async (req, res, next) => {
  try {
    const { paymentId } = req.params;
    const inv = await query(
      `SELECT i.* FROM invoices i
       JOIN payments p ON p.id=i.payment_id
       WHERE i.payment_id=$1 AND i.user_id=$2`,
      [paymentId, req.user.sub],
    );
    if (!inv.rows.length) throw new HttpError(404, 'Recu introuvable');
    res.json({ data: inv.rows[0] });
  } catch (e) { next(e); }
};

exports.stripeWebhook = async (req, res, next) => {
  try {
    const event = req.body;
    if (event?.type === 'payment_intent.succeeded') {
      const pi = event.data.object;
      await query(
        `UPDATE payments SET status='succeeded', paid_at=COALESCE(paid_at, now())
         WHERE stripe_payment_intent_id=$1`, [pi.id]);
    }
    res.json({ received: true });
  } catch (e) { next(e); }
};
