'use strict';

const { query, transaction } = require('../config/database');
const { HttpError } = require('../middleware/error.middleware');

const DAY_MS = 86_400_000;

function toDateOnly(value, field) {
  if (!value) throw new HttpError(400, `${field} requis`);
  const d = new Date(value);
  if (Number.isNaN(d.getTime())) throw new HttpError(400, `${field} invalide`);
  return d.toISOString().substring(0, 10);
}

function nightsBetween(checkIn, checkOut) {
  const nights = Math.round((new Date(checkOut) - new Date(checkIn)) / DAY_MS);
  if (nights <= 0) throw new HttpError(400, 'Plage de dates invalide');
  return nights;
}

async function buildQuote(client, propertyId, rawCheckIn, rawCheckOut, guests = 1) {
  const checkIn = toDateOnly(rawCheckIn, 'checkIn');
  const checkOut = toDateOnly(rawCheckOut, 'checkOut');
  const guestCount = Number(guests || 1);
  const nights = nightsBetween(checkIn, checkOut);
  if (guestCount <= 0) throw new HttpError(400, 'Nombre de voyageurs invalide');

  const propResult = await client.query(
    `SELECT id, price, transaction_type, status FROM properties WHERE id=$1`,
    [propertyId],
  );
  if (!propResult.rows.length) throw new HttpError(404, 'Bien introuvable');
  const property = propResult.rows[0];
  if (!['available', 'reserved'].includes(property.status)) {
    throw new HttpError(409, 'Ce bien n’est pas disponible à la réservation');
  }

  const cfgResult = await client.query(
    `SELECT * FROM short_rental_config WHERE property_id=$1`,
    [propertyId],
  );
  const cfg = cfgResult.rows[0] || {
    min_nights: 1,
    max_nights: 90,
    cleaning_fee: 0,
    service_fee_pct: 5,
    instant_book: true,
    demand_book: true,
    weekend_multiplier: 1.10,
    max_guests: 4,
  };

  if (cfg.min_nights && nights < Number(cfg.min_nights)) {
    throw new HttpError(400, `Séjour minimum ${cfg.min_nights} nuit(s)`);
  }
  if (cfg.max_nights && nights > Number(cfg.max_nights)) {
    throw new HttpError(400, `Séjour maximum ${cfg.max_nights} nuit(s)`);
  }
  if (cfg.max_guests && guestCount > Number(cfg.max_guests)) {
    throw new HttpError(400, `Maximum ${cfg.max_guests} voyageurs`);
  }

  const overlap = await client.query(
    `SELECT id, check_in, check_out, status FROM bookings
     WHERE property_id=$1
       AND status IN ('pending','confirmed')
       AND check_in < $3::date
       AND check_out > $2::date
     LIMIT 1`,
    [propertyId, checkIn, checkOut],
  );
  if (overlap.rows.length) throw new HttpError(409, 'Ces dates sont déjà réservées');

  const basePrice = Number(property.price || 0);
  const dates = await client.query(
    `WITH days AS (
       SELECT generate_series($2::date, $3::date - INTERVAL '1 day', INTERVAL '1 day')::date AS date
     )
     SELECT d.date,
            COALESCE(a.is_available, TRUE) AS is_available,
            CASE
              WHEN a.nightly_price IS NOT NULL AND a.nightly_price > 0 THEN a.nightly_price
              WHEN EXTRACT(ISODOW FROM d.date) IN (5,6) THEN ROUND(($4::numeric * $5::numeric), 2)
              ELSE $4::numeric
            END AS nightly_price,
            CASE
              WHEN a.nightly_price IS NOT NULL AND a.nightly_price > 0 THEN 'manual'
              WHEN EXTRACT(ISODOW FROM d.date) IN (5,6) THEN 'weekend_dynamic'
              ELSE 'base'
            END AS price_source
     FROM days d
     LEFT JOIN availability a ON a.property_id=$1 AND a.date=d.date
     ORDER BY d.date`,
    [propertyId, checkIn, checkOut, basePrice, Number(cfg.weekend_multiplier || 1.10)],
  );

  const unavailable = dates.rows.filter((r) => r.is_available === false);
  if (unavailable.length) {
    throw new HttpError(409, 'Certaines dates ne sont pas disponibles', {
      dates: unavailable.map((r) => r.date),
    });
  }

  const subtotal = dates.rows.reduce((sum, row) => sum + Number(row.nightly_price || 0), 0);
  const cleaning = Number(cfg.cleaning_fee || 0);
  const servicePct = Number(cfg.service_fee_pct || 0);
  const service = Number((((subtotal + cleaning) * servicePct) / 100).toFixed(2));
  const total = Number((subtotal + cleaning + service).toFixed(2));

  return {
    propertyId,
    checkIn,
    checkOut,
    nights,
    guests: guestCount,
    subtotal,
    cleaningFee: cleaning,
    serviceFee: service,
    serviceFeePct: servicePct,
    total,
    currency: 'MAD',
    instantBook: cfg.instant_book !== false,
    requestBook: cfg.demand_book !== false,
    minNights: Number(cfg.min_nights || 1),
    maxNights: Number(cfg.max_nights || 90),
    maxGuests: cfg.max_guests ? Number(cfg.max_guests) : null,
    nightsDetails: dates.rows.map((row) => ({
      date: row.date,
      price: Number(row.nightly_price),
      source: row.price_source,
    })),
  };
}

exports.calendar = async (req, res, next) => {
  try {
    const { id } = req.params;
    const [cfg, avail, booked] = await Promise.all([
      query(`SELECT * FROM short_rental_config WHERE property_id=$1`, [id]),
      query(`SELECT date, is_available, nightly_price FROM availability
             WHERE property_id=$1 AND date >= CURRENT_DATE AND date < CURRENT_DATE + INTERVAL '180 days'
             ORDER BY date`, [id]),
      query(`SELECT id, check_in, check_out, status, booking_type FROM bookings
             WHERE property_id=$1 AND status IN ('confirmed','pending')
             ORDER BY check_in`, [id]),
    ]);
    res.json({
      data: {
        config: cfg.rows[0] || null,
        availability: avail.rows,
        bookings: booked.rows,
      },
    });
  } catch (e) { next(e); }
};

exports.availability = async (req, res, next) => {
  try {
    const { id } = req.params;
    const { checkIn, checkOut, guests } = req.query;
    const quote = await buildQuote({ query }, id, checkIn, checkOut, guests || 1);
    res.json({ data: { available: true, quote } });
  } catch (e) {
    if (e.status === 409) return res.status(409).json({ data: { available: false }, error: { message: e.message, details: e.details } });
    next(e);
  }
};

exports.quote = async (req, res, next) => {
  try {
    const { id } = req.params;
    const { checkIn, checkOut, guests } = req.body;
    const data = await buildQuote({ query }, id, checkIn, checkOut, guests || 1);
    res.json({ data });
  } catch (e) { next(e); }
};

exports.create = async (req, res, next) => {
  try {
    const { id } = req.params;
    const { checkIn, checkOut, guests, notes, mode } = req.body;
    const result = await transaction(async (c) => {
      const quote = await buildQuote(c, id, checkIn, checkOut, guests || 1);
      const wantsRequest = mode === 'request';
      if (wantsRequest && !quote.requestBook) throw new HttpError(400, 'Réservation sur demande indisponible');
      if (!wantsRequest && !quote.instantBook) throw new HttpError(400, 'Réservation instantanée indisponible pour ce bien');

      const status = wantsRequest ? 'pending' : 'confirmed';
      const bookingType = wantsRequest ? 'request' : 'instant';
      const b = await c.query(
        `INSERT INTO bookings(
           property_id, client_id, check_in, check_out, guests, total_amount,
           status, notes, booking_type, price_breakdown, confirmed_at
         )
         VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11) RETURNING *`,
        [
          id,
          req.user.sub,
          quote.checkIn,
          quote.checkOut,
          quote.guests,
          quote.total,
          status,
          notes || null,
          bookingType,
          JSON.stringify(quote),
          status === 'confirmed' ? new Date() : null,
        ],
      );

      if (status === 'confirmed') {
        await c.query(
          `INSERT INTO availability(property_id, date, is_available, nightly_price)
           SELECT $1, generate_series($2::date, $3::date - INTERVAL '1 day', INTERVAL '1 day')::date, false, 0
           ON CONFLICT (property_id, date) DO UPDATE SET is_available=false`,
          [id, quote.checkIn, quote.checkOut],
        );
      }
      return b.rows[0];
    });
    res.status(201).json({ data: result });
  } catch (e) { next(e); }
};

exports.mine = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT b.*, p.title, p.slug, p.city_id, c.name AS city,
             (SELECT url FROM property_images WHERE property_id=p.id AND is_cover LIMIT 1) AS cover_url
      FROM bookings b
      JOIN properties p ON p.id = b.property_id
      LEFT JOIN cities c ON c.id = p.city_id
      WHERE b.client_id = $1
      ORDER BY b.created_at DESC`, [req.user.sub]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.cancel = async (req, res, next) => {
  try {
    const { id } = req.params;
    const result = await transaction(async (c) => {
      const r = await c.query(
        `UPDATE bookings SET status='cancelled', cancelled_at=now()
         WHERE id=$1 AND client_id=$2 AND status IN ('pending','confirmed') RETURNING *`,
        [id, req.user.sub],
      );
      if (!r.rows.length) throw new HttpError(404, 'Réservation introuvable');
      if (r.rows[0].booking_type === 'instant') {
        await c.query(
          `UPDATE availability SET is_available=true
           WHERE property_id=$1 AND date >= $2 AND date < $3`,
          [r.rows[0].property_id, r.rows[0].check_in, r.rows[0].check_out],
        );
      }
      return r.rows[0];
    });
    res.json({ data: result });
  } catch (e) { next(e); }
};
