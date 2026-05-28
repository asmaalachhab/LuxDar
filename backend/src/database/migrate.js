'use strict';

/**
 * Exécute toutes les migrations SQL trouvées dans backend/database/migrations
 * dans l'ordre lexicographique.
 */
const fs = require('fs');
const path = require('path');
const { pool } = require('../config/database');

(async () => {
  const dir = path.resolve(__dirname, '../../database/migrations');
  const files = fs.readdirSync(dir).filter((f) => f.endsWith('.sql')).sort();
  // eslint-disable-next-line no-console
  console.log(`[migrate] ${files.length} fichier(s) à appliquer`);
  for (const f of files) {
    const sql = fs.readFileSync(path.join(dir, f), 'utf8');
    process.stdout.write(`  → ${f} ... `);
    try {
      await pool.query(sql);
      // eslint-disable-next-line no-console
      console.log('OK');
    } catch (e) {
      // eslint-disable-next-line no-console
      console.error('FAIL', e.message);
      process.exit(1);
    }
  }
  await pool.end();
  // eslint-disable-next-line no-console
  console.log('[migrate] terminé');
})();
