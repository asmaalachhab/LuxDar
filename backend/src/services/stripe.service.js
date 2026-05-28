'use strict';

let stripeClient = null;

function getStripe() {
  const key = process.env.STRIPE_SECRET_KEY;
  if (!key) return null;
  if (!stripeClient) {
    try {
      // Dependence is declared in package.json. Kept lazy so the backend still starts in demo mode.
      const Stripe = require('stripe');
      stripeClient = new Stripe(key, { apiVersion: '2024-06-20' });
    } catch (_) {
      return null;
    }
  }
  return stripeClient;
}

function toStripeAmount(amount, currency = 'MAD') {
  const zeroDecimal = new Set(['JPY', 'KRW']);
  const value = Number(amount || 0);
  return zeroDecimal.has(String(currency).toUpperCase())
    ? Math.round(value)
    : Math.round(value * 100);
}

async function createPaymentIntent({ amount, currency, metadata }) {
  const stripe = getStripe();
  if (!stripe) return null;
  return stripe.paymentIntents.create({
    amount: toStripeAmount(amount, currency),
    currency: String(currency || 'MAD').toLowerCase(),
    automatic_payment_methods: { enabled: true },
    metadata,
  });
}

async function retrievePaymentIntent(id) {
  const stripe = getStripe();
  if (!stripe || !id) return null;
  return stripe.paymentIntents.retrieve(id);
}

function isConfigured() {
  return Boolean(getStripe());
}

module.exports = { createPaymentIntent, retrievePaymentIntent, isConfigured };
