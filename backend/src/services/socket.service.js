'use strict';

const { Server } = require('socket.io');
const jwt = require('jsonwebtoken');
const env = require('../config/env');
const { query } = require('../config/database');

let io = null;

const userRoom = (userId) => 'user:' + userId;
const conversationRoom = (conversationId) => 'conversation:' + conversationId;

const initSocket = (httpServer) => {
  io = new Server(httpServer, {
    cors: { origin: '*', methods: ['GET', 'POST', 'PUT', 'DELETE'] },
    transports: ['websocket', 'polling'],
  });

  io.use((socket, next) => {
    const token = socket.handshake.auth && socket.handshake.auth.token;
    if (!token) return next(new Error('TOKEN_REQUIRED'));
    try {
      const payload = jwt.verify(token, env.jwt.secret);
      socket.user = payload;
      socket.join(userRoom(payload.sub));
      return next();
    } catch (_) {
      return next(new Error('TOKEN_INVALID_OR_EXPIRED'));
    }
  });

  io.on('connection', (socket) => {
    socket.emit('connected', { userId: socket.user.sub, connectedAt: new Date().toISOString() });

    socket.on('conversation:join', async ({ conversationId } = {}) => {
      if (!conversationId) return;
      const r = await query(
        `SELECT 1 FROM conversations WHERE id=$1 AND (client_id=$2 OR agent_id=$2)`,
        [conversationId, socket.user.sub],
      );
      if (r.rows.length) socket.join(conversationRoom(conversationId));
    });

    socket.on('conversation:leave', ({ conversationId } = {}) => {
      if (conversationId) socket.leave(conversationRoom(conversationId));
    });

    socket.on('typing', async ({ conversationId } = {}) => {
      if (!conversationId) return;
      const r = await query(
        `SELECT client_id, agent_id FROM conversations WHERE id=$1 AND (client_id=$2 OR agent_id=$2)`,
        [conversationId, socket.user.sub],
      );
      if (!r.rows.length) return;
      const conv = r.rows[0];
      const peerId = conv.client_id === socket.user.sub ? conv.agent_id : conv.client_id;
      io.to(userRoom(peerId)).emit('typing', { conversationId, from: socket.user.sub });
    });

    // Compatibilite avec l'ancien appel mobile join/leave.
    socket.on('join', (room) => socket.join(room));
    socket.on('leave', (room) => socket.leave(room));
  });

  return io;
};

const getIO = () => io;

const emitToUser = (userId, event, payload) => {
  if (io && userId) io.to(userRoom(userId)).emit(event, payload);
};

const emitToConversation = (conversationId, event, payload) => {
  if (io && conversationId) io.to(conversationRoom(conversationId)).emit(event, payload);
};

const createNotification = async ({ userId, type = 'system', title, body = null, data = {} }) => {
  if (!userId || !title) return null;
  const r = await query(
    `INSERT INTO notifications(user_id, type, title, body, data)
     VALUES ($1,$2,$3,$4,$5) RETURNING *`,
    [userId, type, title, body, data],
  );
  const notification = r.rows[0];
  emitToUser(userId, 'notification', notification);
  return notification;
};

module.exports = { initSocket, getIO, emitToUser, emitToConversation, createNotification };
