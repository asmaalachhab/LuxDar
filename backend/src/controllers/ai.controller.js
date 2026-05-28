'use strict';

const { query, transaction } = require('../config/database');

const PROPERTY_TYPES = {
  villa: 'villa', villas: 'villa', appartement: 'apartment', appartements: 'apartment', apartment: 'apartment',
  riad: 'riad', maison: 'house', studio: 'studio', terrain: 'land', bureau: 'office', local: 'commercial', commerce: 'commercial',
};
const TRANSACTIONS = {
  acheter: 'sale', achat: 'sale', vente: 'sale', vendre: 'sale', location: 'long_rental', louer: 'long_rental',
  vacances: 'short_rental', nuit: 'short_rental', courte: 'short_rental', séjour: 'short_rental', sejour: 'short_rental',
};
const FEATURE_WORDS = {
  piscine: 'pool', wifi: 'wifi', parking: 'parking', mer: 'sea_view', 'vue mer': 'sea_view', jardin: 'garden', terrasse: 'terrace', ascenseur: 'elevator', sécurité: 'security', securite: 'security',
};

function parseBudget(text) {
  const t = text.toLowerCase().replace(',', '.');
  const m = t.match(/(?:sous|moins de|max|maximum|budget)?\s*(\d+(?:\.\d+)?)\s*(m|million|millions|mdh|dh|mad|k)?/i);
  if (!m) return null;
  let amount = Number(m[1]);
  const unit = (m[2] || '').toLowerCase();
  if (['m', 'million', 'millions', 'mdh'].includes(unit)) amount *= 1000000;
  if (unit === 'k') amount *= 1000;
  if (amount < 1000 && /(dh|mad)/i.test(t) === false) amount *= 1000000;
  return Math.round(amount);
}

function parsePrompt(text) {
  const raw = String(text || '').trim();
  const t = raw.toLowerCase();
  const filters = { raw };
  for (const [word, value] of Object.entries(PROPERTY_TYPES)) if (t.includes(word)) { filters.propertyType = value; break; }
  for (const [word, value] of Object.entries(TRANSACTIONS)) if (t.includes(word)) { filters.transactionType = value; break; }
  const budget = parseBudget(t);
  if (budget) filters.maxPrice = budget;
  const rooms = t.match(/(\d+)\s*(chambre|chambres|ch|pièce|pieces|pièces)/);
  if (rooms) filters.bedrooms = Number(rooms[1]);
  filters.features = Object.entries(FEATURE_WORDS)
    .filter(([word]) => t.includes(word))
    .map(([, code]) => code)
    .filter((v, i, arr) => arr.indexOf(v) === i);
  return filters;
}

async function enrichLocation(filters) {
  const text = filters.raw || '';
  const cities = await query('SELECT name FROM cities ORDER BY length(name) DESC');
  const city = cities.rows.find((c) => text.toLowerCase().includes(String(c.name).toLowerCase()));
  if (city) filters.city = city.name;
  const neighborhoods = await query('SELECT n.name, c.name AS city FROM neighborhoods n JOIN cities c ON c.id=n.city_id ORDER BY length(n.name) DESC');
  const n = neighborhoods.rows.find((row) => text.toLowerCase().includes(String(row.name).toLowerCase()));
  if (n) { filters.neighborhood = n.name; filters.city = filters.city || n.city; }
  return filters;
}

async function findRecommendations(filters, userId) {
  const where = ["p.status = 'available'"];
  const params = [];
  const add = (value) => { params.push(value); return '$' + params.length; };
  if (filters.city) where.push('c.name ILIKE ' + add('%' + filters.city + '%'));
  if (filters.neighborhood) where.push('n.name ILIKE ' + add('%' + filters.neighborhood + '%'));
  if (filters.propertyType) where.push('p.property_type = ' + add(filters.propertyType));
  if (filters.transactionType) where.push('p.transaction_type = ' + add(filters.transactionType));
  if (filters.maxPrice) where.push('p.price <= ' + add(filters.maxPrice));
  if (filters.bedrooms) where.push('p.bedrooms >= ' + add(filters.bedrooms));
  if (filters.features && filters.features.length) {
    where.push(`EXISTS (SELECT 1 FROM property_features pf JOIN features f ON f.id=pf.feature_id WHERE pf.property_id=p.id AND f.code = ANY(${add(filters.features)}))`);
  }
  const sql = `
    SELECT p.id, p.title, p.slug, p.description, p.transaction_type, p.property_type, p.status,
           p.price, p.currency, p.surface_m2, p.rooms, p.bedrooms, p.bathrooms, p.is_luxury,
           p.address, p.latitude, p.longitude, p.rating, p.reviews_count, p.views_count,
           p.favorites_count, p.created_at, c.name AS city, n.name AS neighborhood,
           (SELECT url FROM property_images i WHERE i.property_id=p.id AND i.is_cover ORDER BY i.position LIMIT 1) AS cover_url,
           (CASE WHEN p.is_luxury THEN 8 ELSE 0 END)
           + (CASE WHEN p.rating >= 4.5 THEN 6 ELSE 0 END)
           + LEAST(COALESCE(p.favorites_count,0), 10) AS ai_score
    FROM properties p
    LEFT JOIN cities c ON c.id=p.city_id
    LEFT JOIN neighborhoods n ON n.id=p.neighborhood_id
    WHERE ${where.join(' AND ')}
    ORDER BY ai_score DESC, p.price ASC, p.created_at DESC
    LIMIT 12`;
  const rows = (await query(sql, params)).rows;
  if (userId) {
    await query(
      'INSERT INTO ai_recommendations(user_id, prompt, filters, property_ids) VALUES($1,$2,$3,$4)',
      [userId, filters.raw || null, filters, rows.map((r) => r.id)],
    ).catch(() => {});
  }
  return rows;
}

function buildAnswer(filters, rows) {
  if (!rows.length) return 'Je n’ai pas trouvé de bien exact. Essaie avec une ville, un budget ou un type de bien différent.';
  const parts = [];
  parts.push(`J’ai trouvé ${rows.length} bien(s) correspondant à ta demande.`);
  if (filters.city) parts.push(`Ville : ${filters.city}.`);
  if (filters.propertyType) parts.push(`Type : ${filters.propertyType}.`);
  if (filters.maxPrice) parts.push(`Budget max : ${filters.maxPrice.toLocaleString('fr-MA')} DH.`);
  parts.push('Les meilleurs résultats sont affichés ci-dessous.');
  return parts.join(' ');
}

exports.chat = async (req, res, next) => {
  try {
    const text = String(req.body.message || req.body.prompt || '').trim();
    if (!text) return res.status(400).json({ message: 'Message assistant requis' });
    const filters = await enrichLocation(parsePrompt(text));
    const properties = await findRecommendations(filters, req.user?.sub);
    const lead = await upsertLead(req.user?.sub, text, filters, properties);
    res.json({ data: { answer: buildAnswer(filters, properties), filters, properties, lead } });
  } catch (e) { next(e); }
};

exports.recommendations = async (req, res, next) => {
  try {
    const filters = await enrichLocation(parsePrompt(req.query.q || req.query.prompt || ''));
    Object.assign(filters, {
      city: req.query.city || filters.city,
      neighborhood: req.query.neighborhood || filters.neighborhood,
      propertyType: req.query.type || filters.propertyType,
      transactionType: req.query.transaction || filters.transactionType,
      maxPrice: req.query.maxPrice ? Number(req.query.maxPrice) : filters.maxPrice,
      bedrooms: req.query.bedrooms ? Number(req.query.bedrooms) : filters.bedrooms,
    });
    const properties = await findRecommendations(filters, req.user?.sub);
    res.json({ data: { filters, properties } });
  } catch (e) { next(e); }
};

async function chooseAgent(filters, propertyRows, clientId) {
  const preferredProperty = propertyRows[0];
  if (preferredProperty?.id) {
    const a = await query('SELECT agent_id FROM properties WHERE id=$1 AND agent_id IS NOT NULL LIMIT 1', [preferredProperty.id]);
    if (a.rows[0]?.agent_id) return a.rows[0].agent_id;
  }
  const r = await query(`
    SELECT a.id FROM agents a
    JOIN users u ON u.id=a.user_id
    WHERE u.is_active IS TRUE
    ORDER BY a.is_verified DESC, a.rating DESC NULLS LAST, a.created_at ASC
    LIMIT 1`);
  return r.rows[0]?.id || null;
}

async function upsertLead(userId, prompt, filters, properties) {
  return transaction(async (client) => {
    const agentId = await chooseAgent(filters, properties, userId);
    const r = await client.query(`
      INSERT INTO crm_leads(client_id, assigned_agent_id, source, query_text, filters, budget_max, city, status)
      VALUES($1,$2,'ai_assistant',$3,$4,$5,$6,'new')
      RETURNING id, client_id, assigned_agent_id, source, query_text, filters, budget_max, city, status, created_at`,
      [userId || null, agentId, prompt, filters, filters.maxPrice || null, filters.city || null]);
    if (userId && agentId) {
      await client.query(`
        INSERT INTO client_attributions(client_id, agent_id, lead_id, reason)
        VALUES($1,$2,$3,$4)
        ON CONFLICT (client_id, agent_id) DO UPDATE SET lead_id=EXCLUDED.lead_id, reason=EXCLUDED.reason, updated_at=now()`,
        [userId, agentId, r.rows[0].id, 'Attribution automatique Assistant IA LuxDar']);
    }
    return r.rows[0];
  });
}

exports.createLead = async (req, res, next) => {
  try {
    const text = String(req.body.message || req.body.query || '').trim();
    const filters = await enrichLocation(parsePrompt(text));
    const properties = await findRecommendations(filters, req.user?.sub);
    const lead = await upsertLead(req.user?.sub, text, filters, properties);
    res.status(201).json({ data: lead });
  } catch (e) { next(e); }
};

exports.myLeads = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT l.*, u.first_name, u.last_name, u.email, u.phone
      FROM crm_leads l
      LEFT JOIN users u ON u.id=l.client_id
      WHERE l.client_id=$1 OR l.assigned_agent_id IN (SELECT id FROM agents WHERE user_id=$1)
      ORDER BY l.created_at DESC LIMIT 50`, [req.user.sub]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.assignLead = async (req, res, next) => {
  try {
    const r = await query(`UPDATE crm_leads SET assigned_agent_id=$2, status='assigned', updated_at=now() WHERE id=$1 RETURNING *`, [req.params.id, req.body.agentId]);
    res.json({ data: r.rows[0] });
  } catch (e) { next(e); }
};
