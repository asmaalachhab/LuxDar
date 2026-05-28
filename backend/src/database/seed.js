'use strict';

/**
 * Seed LuxDar — données réalistes pour le marché marocain.
 *  - 19 villes + 60+ quartiers
 *  - 24 équipements
 *  - 12 agents (rôle 'agent', 1 par grande ville)
 *  - 3 comptes de démonstration : admin / agent / client
 *  - 220 biens immobiliers avec prix DH cohérents et 6 à 12 images HD (Unsplash)
 */

const bcrypt = require('bcryptjs');
const { pool, transaction } = require('../config/database');

// ------------------------------------------------------------------ Données

const CITIES = [
  { name: 'Casablanca',  region: 'Casablanca-Settat',     lat: 33.5731, lng: -7.5898, popular: true,  basePrice: 18000 },
  { name: 'Rabat',       region: 'Rabat-Salé-Kénitra',    lat: 34.0209, lng: -6.8416, popular: true,  basePrice: 14000 },
  { name: 'Marrakech',   region: 'Marrakech-Safi',        lat: 31.6295, lng: -7.9811, popular: true,  basePrice: 13000 },
  { name: 'Tanger',      region: 'Tanger-Tétouan-Al H.',  lat: 35.7595, lng: -5.8340, popular: true,  basePrice: 11500 },
  { name: 'Agadir',      region: 'Souss-Massa',           lat: 30.4278, lng: -9.5981, popular: true,  basePrice: 9500  },
  { name: 'Fès',         region: 'Fès-Meknès',            lat: 34.0181, lng: -5.0078, popular: true,  basePrice: 8500  },
  { name: 'Meknès',      region: 'Fès-Meknès',            lat: 33.8935, lng: -5.5473, popular: false, basePrice: 7200  },
  { name: 'Oujda',       region: 'Oriental',              lat: 34.6814, lng: -1.9086, popular: false, basePrice: 6800  },
  { name: 'Tétouan',     region: 'Tanger-Tétouan-Al H.',  lat: 35.5785, lng: -5.3684, popular: false, basePrice: 7500  },
  { name: 'Essaouira',   region: 'Marrakech-Safi',        lat: 31.5085, lng: -9.7595, popular: true,  basePrice: 10500 },
  { name: 'El Jadida',   region: 'Casablanca-Settat',     lat: 33.2316, lng: -8.5007, popular: false, basePrice: 8000  },
  { name: 'Mohammedia',  region: 'Casablanca-Settat',     lat: 33.6864, lng: -7.3833, popular: false, basePrice: 11000 },
  { name: 'Kénitra',     region: 'Rabat-Salé-Kénitra',    lat: 34.2610, lng: -6.5802, popular: false, basePrice: 7800  },
  { name: 'Ifrane',      region: 'Fès-Meknès',            lat: 33.5228, lng: -5.1106, popular: true,  basePrice: 9000  },
  { name: 'Dakhla',      region: 'Dakhla-Oued Ed-Dahab',  lat: 23.6848, lng: -15.9579,popular: true,  basePrice: 8000  },
  { name: 'Laâyoune',    region: 'Laâyoune-Sakia El H.',  lat: 27.1536, lng: -13.2033,popular: false, basePrice: 6500  },
  { name: 'Nador',       region: 'Oriental',              lat: 35.1681, lng: -2.9335, popular: false, basePrice: 7000  },
  { name: 'Safi',        region: 'Marrakech-Safi',        lat: 32.2994, lng: -9.2372, popular: false, basePrice: 6500  },
  { name: 'Beni Mellal', region: 'Béni Mellal-Khénifra',  lat: 32.3373, lng: -6.3498, popular: false, basePrice: 6200  },
];

const NEIGHBORHOODS = {
  Casablanca: ['Anfa', 'Maârif', 'Ain Diab', 'Bourgogne', 'Gauthier', 'Californie', 'Sidi Maârouf', 'CIL'],
  Rabat:      ['Agdal', 'Hay Riad', 'Souissi', 'Les Orangers', 'Hassan', 'Diour Jamaa'],
  Marrakech:  ['Hivernage', 'Palmeraie', 'Guéliz', 'Médina', 'Targa', 'Agdal', 'Amelkis'],
  Tanger:     ['Malabata', 'Marshan', 'Centre-ville', 'Iberia', 'Boukhalef', 'Achakar'],
  Agadir:     ['Founty', 'Talborjt', 'Sonaba', 'Hay Mohammadi', 'Anza'],
  Fès:        ['Médina', 'Ville Nouvelle', 'Saiss', 'Narjiss', 'Atlas'],
  Meknès:     ['Médina', 'Hamria', 'Riad', 'Marjane'],
  Oujda:      ['Centre', 'Al Massira', 'Hay El Qods'],
  Tétouan:    ['Centre', 'Cabo Negro', 'M\'diq'],
  Essaouira: ['Médina', 'Quartier des Dunes', 'Mogador'],
  'El Jadida': ['Centre', 'Sidi Bouzid'],
  Mohammedia: ['Centre', 'Parc', 'Plage'],
  Kénitra:    ['Centre', 'Bir Rami', 'Mehdia'],
  Ifrane:     ['Centre', 'Hay Atlas'],
  Dakhla:     ['Centre', 'PK 25', 'Lassarga'],
  Laâyoune:   ['Centre', 'Maâtalla'],
  Nador:      ['Centre', 'Corniche'],
  Safi:       ['Centre', 'Saâda'],
  'Beni Mellal': ['Centre', 'Ouled Hamdane'],
};

const FEATURES = [
  ['wifi', 'Wi-Fi', 'wifi'],
  ['parking', 'Parking', 'local_parking'],
  ['pool', 'Piscine', 'pool'],
  ['ac', 'Climatisation', 'ac_unit'],
  ['heating', 'Chauffage', 'thermostat'],
  ['balcony', 'Balcon', 'balcony'],
  ['terrace', 'Terrasse', 'deck'],
  ['garden', 'Jardin', 'park'],
  ['sea_view', 'Vue mer', 'waves'],
  ['mountain_view', 'Vue montagne', 'landscape'],
  ['gym', 'Salle de sport', 'fitness_center'],
  ['security', 'Sécurité 24/7', 'security'],
  ['elevator', 'Ascenseur', 'elevator'],
  ['furnished', 'Meublé', 'chair'],
  ['kitchen', 'Cuisine équipée', 'kitchen'],
  ['washer', 'Lave-linge', 'local_laundry_service'],
  ['tv', 'Télévision', 'tv'],
  ['pets', 'Animaux acceptés', 'pets'],
  ['concierge', 'Conciergerie', 'support_agent'],
  ['fireplace', 'Cheminée', 'fireplace'],
  ['jacuzzi', 'Jacuzzi', 'hot_tub'],
  ['rooftop', 'Rooftop', 'roofing'],
  ['bbq', 'Barbecue', 'outdoor_grill'],
  ['workspace', 'Espace travail', 'desk'],
];

// Banques d'images Unsplash (CDN libre, photos HD réelles d'immobilier)
const IMG = {
  villa: [
    'https://images.unsplash.com/photo-1613977257363-707ba9348227?w=1600',
    'https://images.unsplash.com/photo-1600596542815-ffad4c1539a9?w=1600',
    'https://images.unsplash.com/photo-1613490493576-7fde63acd811?w=1600',
    'https://images.unsplash.com/photo-1600585154340-be6161a56a0c?w=1600',
    'https://images.unsplash.com/photo-1564013799919-ab600027ffc6?w=1600',
    'https://images.unsplash.com/photo-1600047509807-ba8f99d2cdde?w=1600',
    'https://images.unsplash.com/photo-1600566753190-17f0baa2a6c3?w=1600',
    'https://images.unsplash.com/photo-1512917774080-9991f1c4c750?w=1600',
    'https://images.unsplash.com/photo-1582268611958-ebfd161ef9cf?w=1600',
    'https://images.unsplash.com/photo-1600585154526-990dced4db0d?w=1600',
    'https://images.unsplash.com/photo-1599809275671-b5942cabc7a2?w=1600',
    'https://images.unsplash.com/photo-1605276374104-dee2a0ed3cd6?w=1600',
  ],
  apartment: [
    'https://images.unsplash.com/photo-1522708323590-d24dbb6b0267?w=1600',
    'https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?w=1600',
    'https://images.unsplash.com/photo-1493809842364-78817add7ffb?w=1600',
    'https://images.unsplash.com/photo-1505691938895-1758d7feb511?w=1600',
    'https://images.unsplash.com/photo-1556909114-f6e7ad7d3136?w=1600',
    'https://images.unsplash.com/photo-1560448204-e02f11c3d0e2?w=1600',
    'https://images.unsplash.com/photo-1567496898669-ee935f5f647a?w=1600',
    'https://images.unsplash.com/photo-1554995207-c18c203602cb?w=1600',
    'https://images.unsplash.com/photo-1493663284031-b7e3aefcae8e?w=1600',
    'https://images.unsplash.com/photo-1631679706909-1844bbd07221?w=1600',
  ],
  house: [
    'https://images.unsplash.com/photo-1568605114967-8130f3a36994?w=1600',
    'https://images.unsplash.com/photo-1580587771525-78b9dba3b914?w=1600',
    'https://images.unsplash.com/photo-1570129477492-45c003edd2be?w=1600',
    'https://images.unsplash.com/photo-1571939228382-b2f2b585ce15?w=1600',
    'https://images.unsplash.com/photo-1583608205776-bfd35f0d9f83?w=1600',
    'https://images.unsplash.com/photo-1599423300746-b62533397364?w=1600',
    'https://images.unsplash.com/photo-1605276374104-dee2a0ed3cd6?w=1600',
  ],
  riad: [
    'https://images.unsplash.com/photo-1539020140153-e479b8c22e70?w=1600',
    'https://images.unsplash.com/photo-1571003123894-1f0594d2b5d9?w=1600',
    'https://images.unsplash.com/photo-1545158535-c3f7168c28b6?w=1600',
    'https://images.unsplash.com/photo-1597212618440-806262de4f6b?w=1600',
    'https://images.unsplash.com/photo-1599619351208-3e6c839d6828?w=1600',
    'https://images.unsplash.com/photo-1578894381163-e72c17f2d45f?w=1600',
    'https://images.unsplash.com/photo-1591825729269-caeb344f6df2?w=1600',
  ],
  studio: [
    'https://images.unsplash.com/photo-1554995207-c18c203602cb?w=1600',
    'https://images.unsplash.com/photo-1502672260266-1c1ef2d93688?w=1600',
    'https://images.unsplash.com/photo-1522444195799-478538b28823?w=1600',
    'https://images.unsplash.com/photo-1560448204-603b3fc33ddc?w=1600',
    'https://images.unsplash.com/photo-1505691938895-1758d7feb511?w=1600',
    'https://images.unsplash.com/photo-1631679706909-1844bbd07221?w=1600',
  ],
  land: [
    'https://images.unsplash.com/photo-1500382017468-9049fed747ef?w=1600',
    'https://images.unsplash.com/photo-1464822759023-fed622ff2c3b?w=1600',
    'https://images.unsplash.com/photo-1501785888041-af3ef285b470?w=1600',
    'https://images.unsplash.com/photo-1502082553048-f009c37129b9?w=1600',
    'https://images.unsplash.com/photo-1418065460487-3e41a6c84dc5?w=1600',
  ],
  commercial: [
    'https://images.unsplash.com/photo-1497366216548-37526070297c?w=1600',
    'https://images.unsplash.com/photo-1556761175-5973dc0f32e7?w=1600',
    'https://images.unsplash.com/photo-1497215842964-222b430dc094?w=1600',
    'https://images.unsplash.com/photo-1497366754035-f200968a6e72?w=1600',
    'https://images.unsplash.com/photo-1604328698692-f76ea9498e76?w=1600',
  ],
  office: [
    'https://images.unsplash.com/photo-1497366216548-37526070297c?w=1600',
    'https://images.unsplash.com/photo-1497366754035-f200968a6e72?w=1600',
    'https://images.unsplash.com/photo-1604328698692-f76ea9498e76?w=1600',
    'https://images.unsplash.com/photo-1556761175-5973dc0f32e7?w=1600',
    'https://images.unsplash.com/photo-1564069114553-7215e1ff1890?w=1600',
  ],
};

const PROPERTY_TYPES = ['apartment', 'villa', 'house', 'riad', 'studio', 'land', 'commercial', 'office'];
const TRANSACTIONS  = ['short_rental', 'long_rental', 'sale'];

// ------------------------------------------------------------------ Helpers

const rand    = (min, max) => Math.floor(Math.random() * (max - min + 1)) + min;
const pick    = (arr)      => arr[rand(0, arr.length - 1)];
const pickN   = (arr, n)   => [...arr].sort(() => Math.random() - 0.5).slice(0, n);
const slugify = (s)        => s.toLowerCase()
  .normalize('NFD').replace(/[̀-ͯ]/g, '')
  .replace(/[^a-z0-9]+/g, '-').replace(/^-|-$/g, '')
  .slice(0, 220);

const priceFor = (type, txn, surface, basePricePerM2, isLuxury) => {
  const luxMult = isLuxury ? 1.8 : 1.0;
  if (txn === 'sale') {
    if (type === 'land')       return Math.round(surface * basePricePerM2 * 0.35 * luxMult);
    if (type === 'commercial') return Math.round(surface * basePricePerM2 * 1.3  * luxMult);
    return Math.round(surface * basePricePerM2 * luxMult);
  }
  if (txn === 'long_rental') {
    const saleEq = surface * basePricePerM2;
    return Math.round(saleEq * 0.004 * luxMult);
  }
  return Math.round(Math.max(350, surface * (basePricePerM2 / 9000) * 50 * luxMult));
};

const titleFor = (type, txn, city, neighborhood, isLuxury) => {
  const lux = isLuxury ? 'de luxe ' : '';
  const labels = {
    apartment:  `Appartement ${lux}à ${city} — ${neighborhood}`,
    villa:      `Villa ${lux}à ${city} — ${neighborhood}`,
    house:      `Maison ${lux}à ${city} — ${neighborhood}`,
    riad:       `Riad ${lux}à ${city} — ${neighborhood}`,
    studio:     `Studio ${lux}à ${city} — ${neighborhood}`,
    land:       `Terrain à ${city} — ${neighborhood}`,
    commercial: `Local commercial à ${city} — ${neighborhood}`,
    office:     `Bureau à ${city} — ${neighborhood}`,
  };
  const txnLabel = txn === 'sale' ? ' à vendre'
                 : txn === 'long_rental' ? ' à louer (longue durée)'
                 : ' en location courte durée';
  return labels[type] + txnLabel;
};

const descFor = (type, txn, city, neighborhood, surface, beds, isLuxury) => {
  const luxTxt = isLuxury ? ' Finitions haut de gamme, prestations premium et matériaux nobles.' : '';
  return `Magnifique ${type} situé(e) dans le quartier prisé de ${neighborhood}, à ${city}. ` +
         `Surface de ${surface} m², ${beds} chambre(s).${luxTxt} ` +
         `Idéalement placé(e), proche des commodités, des écoles et des centres d'intérêt. ` +
         `Une opportunité rare sur le marché immobilier marocain.`;
};

// ------------------------------------------------------------------ Seed

async function seed() {
  // eslint-disable-next-line no-console
  console.log('[seed] démarrage');

  await transaction(async (c) => {
    await c.query('TRUNCATE property_features, property_images, properties, agents, otp_codes, refresh_tokens, favorites, favorite_lists, reviews, messages, conversations, payments, notifications, reports, search_alerts, documents RESTART IDENTITY CASCADE');
    await c.query('TRUNCATE neighborhoods RESTART IDENTITY CASCADE');
    await c.query('TRUNCATE cities RESTART IDENTITY CASCADE');
    await c.query('TRUNCATE features RESTART IDENTITY CASCADE');
    await c.query('DELETE FROM users');

    const cityIds = {};
    for (const ct of CITIES) {
      const r = await c.query(
        `INSERT INTO cities(name, region, latitude, longitude, is_popular)
         VALUES ($1,$2,$3,$4,$5) RETURNING id`,
        [ct.name, ct.region, ct.lat, ct.lng, ct.popular],
      );
      cityIds[ct.name] = r.rows[0].id;
    }
    console.log(`  ✓ ${CITIES.length} villes`);

    let nbCount = 0;
    const neighIds = {};
    for (const [city, list] of Object.entries(NEIGHBORHOODS)) {
      for (const n of list) {
        const r = await c.query(
          `INSERT INTO neighborhoods(city_id, name) VALUES ($1,$2) RETURNING id`,
          [cityIds[city], n],
        );
        neighIds[`${city}|${n}`] = r.rows[0].id;
        nbCount++;
      }
    }
    console.log(`  ✓ ${nbCount} quartiers`);

    const featIds = {};
    for (const [code, label, icon] of FEATURES) {
      const r = await c.query(
        `INSERT INTO features(code,label,icon) VALUES ($1,$2,$3) RETURNING id`,
        [code, label, icon],
      );
      featIds[code] = r.rows[0].id;
    }
    console.log(`  ✓ ${FEATURES.length} équipements`);

    const pwdHash = await bcrypt.hash('123456', 10);
    await c.query(
      `INSERT INTO users(email, password_hash, first_name, last_name, role, email_verified, phone, language)
       VALUES ('admin@luxdar.ma',$1,'Admin','LuxDar','admin',TRUE,'+212600000001','fr')`,
      [pwdHash],
    );
    const clientId = (await c.query(
      `INSERT INTO users(email, password_hash, first_name, last_name, role, email_verified, phone, language)
       VALUES ('client@luxdar.ma',$1,'Youssef','Demo','client',TRUE,'+212600000002','fr') RETURNING id`,
      [pwdHash],
    )).rows[0].id;
    const demoAgent = (await c.query(
      `INSERT INTO users(email, password_hash, first_name, last_name, role, email_verified, phone, language)
       VALUES ('agent@luxdar.ma',$1,'Sara','Bennani','agent',TRUE,'+212600000003','fr') RETURNING id`,
      [pwdHash],
    )).rows[0].id;
    await c.query(
      `INSERT INTO agents(user_id, agency_name, bio, rating, total_reviews, is_verified, license_number)
       VALUES ($1, 'LuxDar Premium', 'Spécialiste de l''immobilier de luxe au Maroc.', 4.9, 142, TRUE, 'MA-LIC-0001')`,
      [demoAgent],
    );
    await c.query(
      `INSERT INTO users(email, password_hash, first_name, last_name, role, email_verified, phone, language)
       VALUES ('owner@luxdar.ma',$1,'Propriétaire','Maroc','owner',TRUE,'+212600000004','fr')`,
      [pwdHash],
    );
    console.log('  ✓ comptes démo : admin / client / agent / owner (mdp : 123456)');

    const agentIds = [];
    {
      const aRow = (await c.query(`SELECT id FROM agents WHERE user_id=$1`, [demoAgent])).rows[0];
      agentIds.push(aRow.id);
    }
    const agencyNames = ['Atlas Realty', 'Médina Estates', 'Royal Properties', 'Casa Prime', 'Riad & Co',
                         'Ocean Homes', 'Sahara Invest', 'Phoenix Realty', 'Cèdres Immo', 'Andalus Estates', 'Marrakech Luxe'];
    for (let i = 0; i < agencyNames.length; i++) {
      const u = (await c.query(
        `INSERT INTO users(email, password_hash, first_name, last_name, role, email_verified, language)
         VALUES ($1,$2,$3,$4,'agent',TRUE,'fr') RETURNING id`,
        [`agent${i + 2}@luxdar.ma`, pwdHash, `Agent${i + 2}`, agencyNames[i].split(' ')[0]],
      )).rows[0].id;
      const a = (await c.query(
        `INSERT INTO agents(user_id, agency_name, bio, rating, total_reviews, is_verified)
         VALUES ($1,$2,$3,$4,$5,TRUE) RETURNING id`,
        [u, agencyNames[i], 'Agent immobilier vérifié LuxDar.', (4 + Math.random()).toFixed(2), rand(20, 200)],
      )).rows[0].id;
      agentIds.push(a);
    }
    console.log(`  ✓ ${agentIds.length} agents`);

    const N_PROPERTIES = 220;
    let pCount = 0;
    for (let i = 0; i < N_PROPERTIES; i++) {
      const city = pick(CITIES);
      const neighList = NEIGHBORHOODS[city.name];
      const neighborhood = pick(neighList);
      const type = pick(PROPERTY_TYPES);
      const txn  = pick(TRANSACTIONS);

      const surface = type === 'land'      ? rand(150, 5000)
                    : type === 'studio'    ? rand(25, 55)
                    : type === 'apartment' ? rand(60, 220)
                    : type === 'villa'     ? rand(180, 850)
                    : type === 'riad'      ? rand(140, 600)
                    : type === 'house'     ? rand(80, 320)
                    : type === 'office'    ? rand(40, 400)
                    :                        rand(50, 500);

      const beds  = ['land', 'commercial', 'office'].includes(type) ? 0
                  : type === 'studio' ? 0 : rand(1, 6);
      const baths = ['land', 'office'].includes(type) ? 0 : Math.max(1, Math.ceil(beds / 2));
      const isLuxury = ['villa', 'riad'].includes(type) || Math.random() < 0.18;
      const price = priceFor(type, txn, surface, city.basePrice, isLuxury);

      const lat = city.lat + (Math.random() - 0.5) * 0.08;
      const lng = city.lng + (Math.random() - 0.5) * 0.08;

      const title = titleFor(type, txn, city.name, neighborhood, isLuxury);
      const slug  = `${slugify(title)}-${i + 1}`;
      const desc  = descFor(type, txn, city.name, neighborhood, surface, beds, isLuxury);

      const r = await c.query(
        `INSERT INTO properties(
          agent_id, title, slug, description, transaction_type, property_type, status,
          price, currency, surface_m2, rooms, bedrooms, bathrooms, is_luxury,
          city_id, neighborhood_id, address, latitude, longitude, published_at, views_count, favorites_count
        ) VALUES ($1,$2,$3,$4,$5,$6,'available',$7,'MAD',$8,$9,$9,$10,$11,$12,$13,$14,$15,$16, now(),$17,$18) RETURNING id`,
        [
          pick(agentIds), title, slug, desc, txn, type,
          price, surface, beds, baths, isLuxury,
          cityIds[city.name], neighIds[`${city.name}|${neighborhood}`],
          `${neighborhood}, ${city.name}`, lat, lng, rand(0, 8000), rand(0, 600),
        ],
      );
      const propId = r.rows[0].id;

      const imgPool = IMG[type] || IMG.house;
      const n = rand(6, Math.min(12, imgPool.length));
      const imgs = pickN(imgPool, n);
      for (let k = 0; k < imgs.length; k++) {
        await c.query(
          `INSERT INTO property_images(property_id, url, is_cover, position) VALUES ($1,$2,$3,$4)`,
          [propId, imgs[k], k === 0, k],
        );
      }

      const codes = pickN(FEATURES.map((f) => f[0]).filter((co) => {
        if (type === 'land')       return ['parking', 'sea_view', 'mountain_view'].includes(co) || Math.random() < 0.2;
        if (type === 'office')     return !['pool', 'garden', 'pets', 'bbq', 'fireplace', 'jacuzzi'].includes(co);
        if (type === 'commercial') return !['pool', 'garden', 'pets', 'bbq', 'fireplace', 'jacuzzi'].includes(co);
        return true;
      }), rand(4, 9));
      for (const code of codes) {
        await c.query(
          `INSERT INTO property_features(property_id, feature_id) VALUES ($1,$2) ON CONFLICT DO NOTHING`,
          [propId, featIds[code]],
        );
      }
      pCount++;
    }
    console.log(`  ✓ ${pCount} biens créés avec images et équipements`);

    await c.query(`INSERT INTO favorite_lists(user_id, name, is_default) VALUES ($1,'Mes favoris',TRUE)`, [clientId]);
  });

  await pool.end();
  // eslint-disable-next-line no-console
  console.log('[seed] terminé ✓');
}

seed().catch((e) => {
  // eslint-disable-next-line no-console
  console.error('[seed] erreur', e);
  process.exit(1);
});
