import crypto from 'crypto';
import { creditOfferwall } from '../_lib/offerwall-credit.js';

function cpxSecureHash(transId, appSecureHash) {
  return crypto.createHash('md5').update(`${transId}-${appSecureHash}`).digest('hex');
}

function coinsFromUsd(amountUsd) {
  const rate = Number(process.env.COINS_PER_USD || 100);
  return Math.round(Number(amountUsd) * rate);
}

export default async function handler(req, res) {
  if (req.method !== 'GET') {
    return res.status(405).setHeader('Allow', 'GET').send('Method not allowed');
  }

  const appSecureHash = process.env.CPX_SECURE_HASH;
  if (!appSecureHash) {
    console.error('[cpx] CPX_SECURE_HASH no configurado');
    return res.status(500).send('Server misconfigured');
  }

  const q = req.query;
  const status = String(q.status ?? '');
  const transId = String(q.trans_id ?? q.transId ?? '');
  const userId = String(
    q.ext_user_id ?? q.user_id ?? q.userId ?? q.subid ?? q.subid_1 ?? ''
  );
  const amountUsd = q.amount_usd ?? q.amountUsd;
  const amountLocal = q.amount_local ?? q.amountLocal;
  const secureHash = String(q.secure_hash ?? q.secureHash ?? '');

  if (!transId || !userId || !status) {
    return res.status(400).send('Missing parameters');
  }

  if (!secureHash) {
    console.warn('[cpx] Falta secure_hash', { userId, transId });
    return res.status(401).send('Missing hash');
  }

  const expected = cpxSecureHash(transId, appSecureHash);
  if (expected !== secureHash) {
    console.warn('[cpx] Hash inválido', { userId, transId });
    return res.status(401).send('Invalid hash');
  }

  // 1 = completada, 2 = cancelada/reversada
  if (status === '2') {
    return res.status(200).send('1');
  }

  if (status !== '1') {
    return res.status(200).send('1');
  }

  let coins = 0;
  if (amountUsd != null && amountUsd !== '') {
    coins = coinsFromUsd(amountUsd);
  } else if (amountLocal != null && amountLocal !== '') {
    coins = Math.round(Number(amountLocal));
  }

  if (!Number.isFinite(coins) || coins <= 0) {
    return res.status(400).send('Invalid reward');
  }

  try {
    await creditOfferwall({
      userId,
      coins,
      network: 'CPX Research',
      transactionId: transId,
      revenue: amountUsd != null && amountUsd !== '' ? Number(amountUsd) : null,
      offerName: 'Encuesta CPX',
    });
    return res.status(200).send('1');
  } catch (err) {
    console.error('[cpx] Error acreditando', err);
    return res.status(500).send(err.message || 'Credit failed');
  }
}
