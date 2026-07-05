export function getSupabaseServiceConfig() {
  const supabaseUrl = process.env.SUPABASE_URL;
  const serviceKey =
    process.env.SUPABASE_SERVICE_ROLE_KEY ||
    process.env.SERVICE_ROLE_KEY ||
    process.env.SUPABASE_KEY;

  if (!supabaseUrl || !serviceKey) {
    throw new Error('Faltan SUPABASE_URL y una clave service_role en Vercel');
  }

  return { supabaseUrl, serviceKey };
}

export async function creditOfferwall({
  userId,
  coins,
  network,
  transactionId,
  revenue = null,
  offerName = null,
}) {
  const { supabaseUrl, serviceKey } = getSupabaseServiceConfig();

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
      p_network: network,
      p_transaction_id: transactionId,
      p_revenue: revenue != null ? Number(revenue) : null,
      p_offer_name: offerName,
    }),
  });

  const body = await res.text();
  if (!res.ok) {
    throw new Error(body || `Supabase RPC error ${res.status}`);
  }

  return body ? JSON.parse(body) : { ok: true };
}