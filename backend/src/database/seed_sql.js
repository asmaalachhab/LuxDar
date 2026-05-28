'use strict';

/**
 * Exécute les fichiers SQL de backend/database/seeds dans l'ordre.
 * Utilisé pour les seeds complémentaires idempotents, sans supprimer les données.
 */
const fs = require('fs');
const path = require('path');
const { pool } = require('../config/database');

(async () => {
  const dir = path.resolve(__dirname, '../../database/seeds');
  if (!fs.existsSync(dir)) {
    // eslint-disable-next-line no-console
    console.log('[seed:sql] aucun dossier seeds SQL');
    await pool.end();
    return;
  }

  const files = fs.readdirSync(dir).filter((f) => f.endsWith('.sql')).sort();
  // eslint-disable-next-line no-console
  console.log(`[seed:sql] ${files.length} fichier(s) à appliquer`);

  for (const file of files) {
    const sql = fs.readFileSync(path.join(dir, file), 'utf8');
    process.stdout.write(`  → ${file} ... `);
    try {
      await pool.query(sql);
      // eslint-disable-next-line no-console
      console.log('OK');
    } catch (error) {
      // eslint-disable-next-line no-console
      console.error('FAIL', error.message);
      process.exit(1);
    }
  }

  await pool.end();
  // eslint-disable-next-line no-console
  console.log('[seed:sql] terminé');
})();
