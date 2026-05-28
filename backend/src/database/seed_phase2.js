'use strict';

/**
 * Seed Phase 2 : Points d'intérêt + configuration courte durée + dispos.
 * À lancer après le seed Phase 1.  `npm run db:seed:phase2`
 */

const { pool, transaction } = require('../config/database');

const rand  = (min, max) => Math.floor(Math.random() * (max - min + 1)) + min;
const jitter = () => (Math.random() - 0.5) * 0.06;

// POIs représentatifs par grande ville
const POI_DEFS = {
  Casablanca: [
    ['airport',   'Aéroport Mohammed V',        33.3673, -7.5898],
    ['beach',     'Corniche Ain Diab',          33.6043, -7.6747],
    ['mall',      'Morocco Mall',               33.5895, -7.6797],
    ['mall',      'Anfa Place',                 33.5928, -7.6618],
    ['hospital',  'CHU Ibn Rochd',              33.5708, -7.6312],
    ['mosque',    'Mosquée Hassan II',          33.6086, -7.6326],
    ['school',    'Lyautey',                    33.5836, -7.6184],
  ],
  Rabat: [
    ['airport',   'Aéroport Rabat-Salé',        34.0521, -6.7515],
    ['beach',     'Plage des Nations',          34.1430, -6.7237],
    ['mall',      'Mega Mall',                  33.9913, -6.8584],
    ['hospital',  'CHU Ibn Sina',               34.0058, -6.8385],
    ['mosque',    'Mosquée Hassan',             34.0240, -6.8225],
  ],
  Marrakech: [
    ['airport',   'Aéroport Menara',            31.6069, -8.0363],
    ['mall',      'Menara Mall',                31.6321, -8.0119],
    ['mosque',    'Mosquée Koutoubia',          31.6243, -7.9892],
    ['hospital',  'CHU Mohammed VI',            31.6612, -8.0186],
    ['cafe',      'Café Glacier Place Jemaa',   31.6258, -7.9892],
  ],
  Tanger: [
    ['airport',   'Aéroport Ibn Battouta',      35.7269, -5.9168],
    ['beach',     'Plage Malabata',             35.7782, -5.7846],
    ['mall',      'Tanger City Mall',           35.7430, -5.8260],
    ['mosque',    'Grande Mosquée',             35.7842, -5.8092],
  ],
  Agadir: [
    ['airport',   'Aéroport Al Massira',        30.3812, -9.5468],
    ['beach',     'Plage d\'Agadir',            30.4202, -9.6098],
    ['mall',      'Marina Mall',                30.4262, -9.6232],
  ],
  Fès:   [['mosque', 'Mosquée Karaouiyne', 34.0648, -4.9737], ['airport', 'Aéroport Saïs', 33.9273, -4.9778]],
  Tétouan:[['beach', 'M\'diq', 35.6829, -5.3263]],
  Essaouira:[['beach', 'Plage d\'Essaouira', 31.5125, -9.7708]],
  Dakhla:[['beach', 'Lagune de Dakhla', 23.7185, -15.9319]],
};

const SHORT_RENTAL_DEFAULTS = {
  min_nights: 1, max_nights: 90, cleaning_fee: 250, service_fee_pct: 5.0,
  instant_book: true, check_in_time: '15:00', check_out_time: '11:00', max_guests: 4,
};

async function run() {
  console.log('[seed phase2] démarrage');
  await transaction(async (c) => {
    // Vider les tables phase 2
    await c.query('TRUNCATE points_of_interest RESTART IDENTITY CASCADE');
    await c.query('TRUNCATE availability RESTART IDENTITY CASCADE');
    await c.query('DELETE FROM short_rental_config');

    // POIs
    const cities = await c.query('SELECT id, name FROM cities');
    const cityByName = Object.fromEntries(cities.rows.map((r) => [r.name, r.id]));
    let poiCount = 0;
    for (const [city, list] of Object.entries(POI_DEFS)) {
      const cid = cityByName[city];
      if (!cid) continue;
      for (const [type, name, lat, lng] of list) {
        await c.query(
          `INSERT INTO points_of_interest(city_id, type, name, latitude, longitude)
           VALUES ($1,$2,$3,$4,$5)`,
          [cid, type, name, lat, lng],
        );
        poiCount++;
      }
    }
    console.log(`  ✓ ${poiCount} points d'intérêt`);

    // Pour chaque bien short_rental : config + 60 jours de dispos
    const props = await c.query(
      `SELECT id, price FROM properties WHERE transaction_type='short_rental' AND status='available'`,
    );
    let avCount = 0;
    for (const p of props.rows) {
      await c.query(
        `INSERT INTO short_rental_config(property_id, min_nights, max_nights, cleaning_fee, service_fee_pct, instant_book, max_guests)
         VALUES ($1,$2,$3,$4,$5,$6,$7)`,
        [p.id,
          SHORT_RENTAL_DEFAULTS.min_nights,
          SHORT_RENTAL_DEFAULTS.max_nights,
          SHORT_RENTAL_DEFAULTS.cleaning_fee,
          SHORT_RENTAL_DEFAULTS.service_fee_pct,
          Math.random() > 0.3, // 70% instant book
          rand(2, 10),
        ],
      );
      // 60 jours à partir d'aujourd'hui
      const today = new Date();
      for (let d = 0; d < 60; d++) {
        const date = new Date(today);
        date.setDate(today.getDate() + d);
        const iso = date.toISOString().slice(0, 10);
        // ~15% indisponibles aléatoirement
        const available = Math.random() > 0.15;
        await c.query(
          `INSERT INTO availability(property_id, date, is_available, nightly_price)
           VALUES ($1,$2,$3,$4) ON CONFLICT (property_id,date) DO NOTHING`,
          [p.id, iso, available, p.price],
        );
        avCount++;
      }
    }
    console.log(`  ✓ ${props.rows.length} configs courte durée, ${avCount} jours de calendrier`);
  });
  await pool.end();
  console.log('[seed phase2] terminé ✓');
}

run().catch((e) => { console.error('[seed phase2] erreur', e); process.exit(1); });
