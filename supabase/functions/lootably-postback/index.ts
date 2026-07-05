import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { crypto } from "https://deno.land/std@0.224.0/crypto/mod.ts";

async function sha256Hex(text: string): Promise<string> {
  const data = new TextEncoder().encode(text);
  const hash = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(hash))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

Deno.serve(async (req) => {
  if (req.method !== "GET") {
    return new Response("Method not allowed", { status: 405 });
  }

  const secret = Deno.env.get("LOOTABLY_POSTBACK_SECRET");
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

  if (!secret || !supabaseUrl || !serviceKey) {
    return new Response("Server misconfigured", { status: 500 });
  }

  const url = new URL(req.url);
  const q = url.searchParams;
  const userID = q.get("userID") ?? "";
  const transactionID = q.get("transactionID") ?? "";
  const ip = q.get("ip") ?? q.get("userIP") ?? "";
  const revenue = q.get("revenue") ?? "";
  const currencyReward = q.get("currencyReward") ?? q.get("reward") ?? "";
  const offerName = q.get("offerName");
  const hash = q.get("hash") ?? "";
  const status = q.get("status");

  if (!userID || !transactionID || !currencyReward || !hash) {
    return new Response("Missing parameters", { status: 400 });
  }

  const expected = await sha256Hex(`${userID}${ip}${revenue}${currencyReward}${secret}`);
  if (expected !== hash) {
    return new Response("Invalid hash", { status: 401 });
  }

  if (status === "0") {
    return new Response("1", { status: 200 });
  }

  const coins = Math.round(Number(currencyReward));
  if (!Number.isFinite(coins) || coins < 0) {
    return new Response("Invalid reward", { status: 400 });
  }

  const sb = createClient(supabaseUrl, serviceKey);
  const { error } = await sb.rpc("process_offerwall_postback", {
    p_user_id: userID,
    p_coins: coins,
    p_network: "Lootably",
    p_transaction_id: transactionID,
    p_revenue: revenue ? Number(revenue) : null,
    p_offer_name: offerName,
  });

  if (error) {
    console.error(error);
    return new Response(error.message, { status: 500 });
  }

  return new Response("1", { status: 200 });
});