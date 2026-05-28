'use strict';

/**
 * Vérification des id_token Google et Apple en utilisant les JWKs publics
 * exposés par chaque provider. Aucune dépendance externe nécessaire (utilise
 * jsonwebtoken + crypto Node natif).
 */

const https = require('https');
const crypto = require('crypto');
const jwt = require('jsonwebtoken');

const GOOGLE_JWKS = 'https://www.googleapis.com/oauth2/v3/certs';
const APPLE_JWKS  = 'https://appleid.apple.com/auth/keys';

const _cache = { google: null, apple: null };
const TTL = 60 * 60 * 1000;

const fetchJson = (url) => new Promise((resolve, reject) => {
  https.get(url, (res) => {
    let data = '';
    res.on('data', (c) => (data += c));
    res.on('end', () => {
      try { resolve(JSON.parse(data)); } catch (e) { reject(e); }
    });
  }).on('error', reject);
});

const jwks = async (provider) => {
  const now = Date.now();
  if (_cache[provider] && _cache[provider].fetched + TTL > now) return _cache[provider].keys;
  const url = provider === 'google' ? GOOGLE_JWKS : APPLE_JWKS;
  const json = await fetchJson(url);
  _cache[provider] = { fetched: now, keys: json.keys };
  return json.keys;
};

const jwkToPem = (jwk) => {
  // Conversion RSA JWK -> PEM via crypto natif (Node 16+)
  return crypto.createPublicKey({ key: jwk, format: 'jwk' })
    .export({ format: 'pem', type: 'spki' });
};

async function verify(provider, idToken, expectedAudience) {
  const decoded = jwt.decode(idToken, { complete: true });
  if (!decoded) throw new Error('id_token invalide');
  const kid = decoded.header.kid;
  const keys = await jwks(provider);
  const jwk = keys.find((k) => k.kid === kid);
  if (!jwk) throw new Error('Clé JWK introuvable');
  const pem = jwkToPem(jwk);
  const issuer = provider === 'google'
    ? ['https://accounts.google.com', 'accounts.google.com']
    : 'https://appleid.apple.com';
  return jwt.verify(idToken, pem, {
    algorithms: ['RS256'],
    audience: expectedAudience,
    issuer,
  });
}

module.exports = {
  verifyGoogle: (idToken, audience) => verify('google', idToken, audience),
  verifyApple:  (idToken, audience) => verify('apple',  idToken, audience),
};
