'use strict';

const { query, transaction } = require('../config/database');
const { HttpError } = require('../middleware/error.middleware');
const { getIO, emitToConversation, createNotification } = require('../services/socket.service');

exports.threads = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT
        c.id, c.property_id, c.client_id, c.agent_id, c.created_at,
        p.title AS property_title,
        (SELECT url FROM property_images WHERE property_id=c.property_id AND is_cover LIMIT 1) AS cover_url,
        CASE WHEN c.client_id = $1 THEN
          (SELECT first_name FROM users WHERE id=c.agent_id) ELSE
          (SELECT first_name FROM users WHERE id=c.client_id) END AS peer_first_name,
        CASE WHEN c.client_id = $1 THEN
          (SELECT last_name FROM users WHERE id=c.agent_id) ELSE
          (SELECT last_name FROM users WHERE id=c.client_id) END AS peer_last_name,
        CASE WHEN c.client_id = $1 THEN
          (SELECT avatar_url FROM users WHERE id=c.agent_id) ELSE
          (SELECT avatar_url FROM users WHERE id=c.client_id) END AS peer_avatar_url,
        (SELECT body FROM messages WHERE conversation_id=c.id ORDER BY created_at DESC LIMIT 1) AS last_message,
        (SELECT created_at FROM messages WHERE conversation_id=c.id ORDER BY created_at DESC LIMIT 1) AS last_message_at,
        (SELECT COUNT(*) FROM messages WHERE conversation_id=c.id AND sender_id <> $1 AND read_at IS NULL) AS unread
      FROM conversations c
      LEFT JOIN properties p ON p.id = c.property_id
      WHERE c.client_id = $1 OR c.agent_id = $1
      ORDER BY last_message_at DESC NULLS LAST`, [req.user.sub]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.messages = async (req, res, next) => {
  try {
    const r = await query(`
      SELECT id, sender_id, body, attachment_url, read_at, created_at
      FROM messages WHERE conversation_id=$1
      ORDER BY created_at ASC LIMIT 200`, [req.params.id]);
    // Marquer les messages recus comme lus
    await query(`
      UPDATE messages SET read_at = now()
      WHERE conversation_id=$1 AND sender_id <> $2 AND read_at IS NULL`,
      [req.params.id, req.user.sub]);
    res.json({ data: r.rows });
  } catch (e) { next(e); }
};

exports.openConversation = async (req, res, next) => {
  try {
    const { propertyId } = req.body;
    if (!propertyId) throw new HttpError(400, 'propertyId requis');
    // Retrouver l'agent du bien
    const a = await query(`
      SELECT a.user_id FROM properties p
      JOIN agents a ON a.id = p.agent_id
      WHERE p.id = $1`, [propertyId]);
    if (!a.rows.length) throw new HttpError(404, 'Agent introuvable');
    const agentUserId = a.rows[0].user_id;
    if (agentUserId === req.user.sub) throw new HttpError(400, 'Vous etes deja l\'agent de ce bien');

    const existing = await query(`
      SELECT * FROM conversations
      WHERE property_id=$1 AND client_id=$2 AND agent_id=$3 LIMIT 1`,
      [propertyId, req.user.sub, agentUserId]);
    if (existing.rows.length) return res.json({ data: existing.rows[0] });
    const r = await query(`
      INSERT INTO conversations(property_id, client_id, agent_id)
      VALUES ($1,$2,$3) RETURNING *`,
      [propertyId, req.user.sub, agentUserId]);
    res.status(201).json({ data: r.rows[0] });
  } catch (e) { next(e); }
};

exports.send = async (req, res, next) => {
  try {
    const { body, attachmentUrl } = req.body;
    if (!body && !attachmentUrl) throw new HttpError(400, 'body ou attachment requis');
    const out = await transaction(async (c) => {
      // Verifier que l'utilisateur fait partie de la conversation
      const conv = await c.query(`
        SELECT * FROM conversations WHERE id=$1 AND (client_id=$2 OR agent_id=$2)`,
        [req.params.id, req.user.sub]);
      if (!conv.rows.length) throw new HttpError(403, 'Acces refuse');
      const m = await c.query(`
        INSERT INTO messages(conversation_id, sender_id, body, attachment_url)
        VALUES ($1,$2,$3,$4) RETURNING *`,
        [req.params.id, req.user.sub, body || null, attachmentUrl || null]);
      return { message: m.rows[0], conv: conv.rows[0] };
    });
    // Notifier les deux participants en realtime
    const io = getIO();
    if (io) {
      const recipientId = out.conv.client_id === req.user.sub
          ? out.conv.agent_id : out.conv.client_id;
      const payload = { conversationId: req.params.id, message: out.message };
      io.to('user:' + recipientId).emit('message', payload);
      io.to('user:' + req.user.sub).emit('message:sent', payload);
      emitToConversation(req.params.id, 'message:new', payload);
    }
    const recipientId = out.conv.client_id === req.user.sub ? out.conv.agent_id : out.conv.client_id;
    await createNotification({
      userId: recipientId,
      type: 'message',
      title: 'Nouveau message',
      body: body ? String(body).slice(0, 160) : 'Piece jointe recue',
      data: { conversationId: req.params.id, messageId: out.message.id },
    });
    res.status(201).json({ data: out.message });
  } catch (e) { next(e); }
};
