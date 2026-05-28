'use strict';

const http = require('http');
const app = require('./app');
const env = require('./config/env');
const { initSocket } = require('./services/socket.service');

const HOST = '0.0.0.0';

const server = http.createServer(app);

initSocket(server);

server.listen(env.port, HOST, () => {
  // eslint-disable-next-line no-console
  console.log(`
  LuxDar API
  → Local   : http://localhost:${env.port}${env.apiPrefix}
  → Réseau  : http://${HOST}:${env.port}${env.apiPrefix}
  → env     : ${env.env}
  `);
});

process.on('unhandledRejection', (err) => {
  // eslint-disable-next-line no-console
  console.error('unhandledRejection', err);
});