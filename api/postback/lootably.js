import crypto from 'crypto';

const JSON_HEADERS = { 'Content-Type': 'application/json' };

function sha256LootablyHash({ userID, ip, revenue, currencyReward, postbackSecret }) {
  const payload = `${userID}${ip}${revenue}${currencyReward}${postbackSecret}`;
  return crypto.createHash('sha256').update(payload).digest('hex');
}

async function creditUser({ userId, coins, transactionId, revenue, offerName }) {
  const supabaseUrl = process.env.SUPABASE_URL;
  const serviceKey =
    process.env.SUPABASE_SERVICE_ROLE_KEY ||
    process.env.SERVICE_ROLE_KEY ||
    process.env.SUPABASE_KEY;

  if (!supabaseUrl || !serviceKey) {
    throw new Error('Faltan SUPABASE_URL y una clave service_role en Vercel');
  }

  const res = await fetch(`${supabaseUrl}/rest/v1/rpc/process_offerwall_postback`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      apikey: serviceKey,
      Authorization: `Bearer ${serviceKey}`,
    },
    body: JSON.stringify({
      p_user_id: userId,
      p_coins: coins,
      p_network: 'Lootably',
      p_transaction_id: transactionId,
      p_revenue: revenue ? Number(revenue) : null,
      p_offer_name: offerName || null,
    }),
  });

  const body = await res.text();
  if (!res.ok) {
    throw new Error(body || `Supabase RPC error ${res.status}`);
  }

  return body ? JSON.parse(body) : { ok: true };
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
    await creditUser({
      userId: String(userID),
      coins,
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