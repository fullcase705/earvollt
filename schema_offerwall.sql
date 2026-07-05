-- ============================================================================
-- EARNVOLT — MIGRACIÓN: Monetización real con Offerwalls (Lootably, etc.)
-- Ejecuta esto en Supabase SQL Editor DESPUÉS del schema principal.
-- ============================================================================

alter table public.webhook_logs
  add column if not exists transaction_id text,
  add column if not exists revenue_usd numeric;

create unique index if not exists webhook_logs_transaction_id_uidx
  on public.webhook_logs (transaction_id)
  where transaction_id is not null and status = 'acreditado';

create or replace function public.process_offerwall_postback(
  p_user_id uuid,
  p_coins integer,
  p_network text,
  p_transaction_id text,
  p_revenue numeric default null,
  p_offer_name text default null
)
returns jsonb
language plpgsql
security definer set search_path = public
as $$
declare
  v_username text;
begin
  if p_transaction_id is not null and exists (
    select 1 from public.webhook_logs
    where transaction_id = p_transaction_id and status = 'acreditado'
  ) then
    return jsonb_build_object('ok', true, 'duplicate', true);
  end if;

  select username into v_username from public.profiles where id = p_user_id;
  if v_username is null then
    insert into public.webhook_logs (network, target_username, coins, status, transaction_id, revenue_usd)
    values (p_network, p_user_id::text, p_coins, 'error: usuario no encontrado', p_transaction_id, p_revenue);
    raise exception 'Usuario no encontrado';
  end if;

  if p_coins <= 0 then
    insert into public.webhook_logs (network, target_username, coins, status, transaction_id, revenue_usd)
    values (p_network, v_username, p_coins, 'omitido: recompensa cero', p_transaction_id, p_revenue);
    return jsonb_build_object('ok', true, 'skipped', true);
  end if;

  update public.profiles
  set coins = coins + p_coins, period_coins = period_coins + p_coins
  where id = p_user_id;

  insert into public.coin_transactions (user_id, amount, type, description)
  values (p_user_id, p_coins, 'webhook', coalesce(p_offer_name, 'Oferta ' || p_network));

  insert into public.webhook_logs (network, target_username, coins, status, transaction_id, revenue_usd)
  values (p_network, v_username, p_coins, 'acreditado', p_transaction_id, p_revenue);

  insert into public.activity_log (username, message)
  values (v_username, 'Completó oferta: +' || p_coins || ' monedas (' || coalesce(p_offer_name, p_network) || ')');

  return jsonb_build_object('ok', true, 'username', v_username, 'coins', p_coins);
end;
$$;

revoke all on function public.process_offerwall_postback(uuid, integer, text, text, numeric, text) from public;
grant execute on function public.process_offerwall_postback(uuid, integer, text, text, numeric, text) to service_role;