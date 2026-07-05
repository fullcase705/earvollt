import crypto from 'crypto';
import { creditOfferwall } from '../_lib/offerwall-credit.js';

function sha256LootablyHash({ userID, ip, revenue, currencyReward, postbackSecret }) {
  const payload = `${userID}${ip}${revenue}${currencyReward}${postbackSecret}`;
  return crypto.createHash('sha256').update(payload).digest('hex');
}

export default async function handler(req, res) {
  if (req.method !== 'GET') {
    return res.status(405).setHeader('Allow', 'GET').send('Method not allowed');
  }

  const secret = process.env.LOOTABLY_POSTBACK_SECRET;
  if (!secret) {
    console.error('[lootably] LOOTABLY_POSTBACK_SECRET no configurado');
    return res.status(500).send('Server misconfigured');
  }

  const {
    userID,
    transactionID,
    ip,
    userIP,
    revenue,
    currencyReward,
    reward,
    offerName,
    hash,
    status,
  } = req.query;

  const userIp = ip || userIP || '';
  const rewardValue = currencyReward ?? reward;

  if (!userID || !transactionID || rewardValue === undefined || !hash) {
    return res.status(400).send('Missing parameters');
  }

  const expectedHash = sha256LootablyHash({
    userID: String(userID),
    ip: String(userIp),
    revenue: String(revenue ?? ''),
    currencyReward: String(rewardValue),
    postbackSecret: secret,
  });

  if (expectedHash !== String(hash)) {
    console.warn('[lootably] Hash inválido', { userID, transactionID });
    return res.status(401).send('Invalid hash');
  }

  if (status === '0') {
    return res.status(200).send('1');
  }

  const coins = Math.round(Number(rewardValue));
  if (!Number.isFinite(coins) || coins < 0) {
    return res.status(400).send('Invalid reward');
  }

  try {
    await creditOfferwall({
      userId: String(userID),
      coins,
      network: 'Lootably',
      transactionId: String(transactionID),
      revenue: revenue ? Number(revenue) : null,
      offerName: offerName ? String(offerName) : null,
    });
    return res.status(200).send('1');
  } catch (err) {
    console.error('[lootably] Error acreditando', err);
    return res.status(500).send(err.message || 'Credit failed');
  }
}