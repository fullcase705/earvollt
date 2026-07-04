-- ============================================================================
-- EARNVOLT — SCHEMA COMPLETO DE SUPABASE
-- ============================================================================
-- INSTRUCCIONES:
-- 1. Ve a tu proyecto en https://supabase.com/dashboard -> SQL Editor
-- 2. Pega TODO este archivo y dale "Run". Se ejecuta una sola vez.
-- 3. Luego de registrarte en la app por primera vez, vuelve aquí y ejecuta:
--      update public.profiles set role = 'admin' where username = 'TU_USUARIO';
--    para convertirte en administrador y ver el Panel de Control.
-- ============================================================================

-- ---------- TABLAS ----------

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  username text unique not null,
  coins integer not null default 10,
  period_coins integer not null default 0,
  tickets integer not null default 0,
  role text not null default 'user' check (role in ('user','admin')),
  last_checkin_date date,
  streak_day integer not null default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.coin_transactions (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  amount integer not null,
  type text not null,
  description text,
  created_at timestamptz not null default now()
);

create table if not exists public.video_views (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  coins_earned integer not null default 1,
  created_at timestamptz not null default now()
);

create table if not exists public.tasks (
  id integer primary key,
  title text not null,
  description text,
  category text,
  reward integer not null,
  active boolean not null default true
);

create table if not exists public.task_completions (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  task_id integer not null references public.tasks(id),
  created_at timestamptz not null default now(),
  unique(user_id, task_id)
);

create table if not exists public.ticket_purchases (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  qty integer not null,
  cost integer not null,
  created_at timestamptz not null default now()
);

create table if not exists public.shop_items (
  id integer primary key,
  title text not null,
  cost integer not null,
  payout_label text not null,
  provider text,
  active boolean not null default true
);

create table if not exists public.redemptions (
  id bigint generated always as identity primary key,
  user_id uuid not null references public.profiles(id) on delete cascade,
  item_id integer not null references public.shop_items(id),
  cost integer not null,
  status text not null default 'pending',
  created_at timestamptz not null default now()
);

create table if not exists public.app_settings (
  id integer primary key default 1 check (id = 1),
  cpm numeric not null default 4.00,
  raffle_prize numeric not null default 10.00,
  leaderboard_prize numeric not null default 15.00,
  raffle_interval_seconds integer not null default 210,
  raffle_mode text not null default 'manual' check (raffle_mode in ('manual','interval')),
  raffle_ends_at timestamptz,
  leaderboard_ends_at timestamptz not null default (now() + interval '7 days')
);

create table if not exists public.raffle_results (
  id bigint generated always as identity primary key,
  winner_id uuid references public.profiles(id) on delete set null,
  winner_username text,
  prize numeric,
  total_tickets integer,
  drawn_at timestamptz not null default now()
);

create table if not exists public.leaderboard_results (
  id bigint generated always as identity primary key,
  results jsonb,
  drawn_at timestamptz not null default now()
);

create table if not exists public.webhook_logs (
  id bigint generated always as identity primary key,
  network text,
  target_username text,
  coins integer,
  status text,
  created_at timestamptz not null default now()
);

create table if not exists public.activity_log (
  id bigint generated always as identity primary key,
  username text,
  message text,
  created_at timestamptz not null default now()
);

-- ---------- SEED DATA ----------

insert into public.app_settings (id) values (1) on conflict (id) do nothing;

insert into public.tasks (id, title, description, category, reward, active) values
  (1, 'Hábitos de Consumo Digital', 'Responde 8 preguntas rápidas sobre las apps que usas a diario. Tiempo estimado: 2 min.', 'Encuesta de Perfil', 20, true),
  (2, 'Instalar Raid Titans', 'Instala el juego desde la app store y completa el tutorial introductorio. Solo nuevos usuarios.', 'Descargar Juego', 50, true),
  (3, 'Evaluar EarnVolt', 'Déjanos una reseña y valoración de 5 estrellas en nuestra tienda simulada. ¡Ayúdanos a crecer!', 'Valoración', 15, true),
  (4, 'Prueba Gratuita de MusicStream', 'Regístrate en la prueba gratuita de 7 días de MusicStream. Se requiere verificación básica.', 'Suscripción de Prueba', 100, true)
on conflict (id) do nothing;

insert into public.shop_items (id, title, cost, payout_label, provider, active) values
  (1, 'Retiro PayPal Cash', 100, 'PayPal $1.00 USD', 'paypal', true),
  (2, 'Retiro PayPal Cash', 500, 'PayPal $5.00 USD', 'paypal', true),
  (3, 'Tarjeta Regalo Amazon', 500, 'Amazon Gift Card $5.00 USD', 'amazon', true),
  (4, 'Tarjeta Google Play', 1000, 'Google Play $10.00 USD', 'googleplay', true)
on conflict (id) do nothing;

-- ---------- ROW LEVEL SECURITY ----------

alter table public.profiles enable row level security;
alter table public.coin_transactions enable row level security;
alter table public.video_views enable row level security;
alter table public.tasks enable row level security;
alter table public.task_completions enable row level security;
alter table public.ticket_purchases enable row level security;
alter table public.shop_items enable row level security;
alter table public.redemptions enable row level security;
alter table public.app_settings enable row level security;
alter table public.raffle_results enable row level security;
alter table public.leaderboard_results enable row level security;
alter table public.webhook_logs enable row level security;
alter table public.activity_log enable row level security;

-- Nadie escribe directo a estas tablas desde el navegador: todo pasa por
-- funciones RPC "security definer" de abajo, que validan cada operación.

create policy "profiles publicas para leaderboard" on public.profiles for select using (true);
create policy "coin_transactions propias" on public.coin_transactions for select using (auth.uid() = user_id);
create policy "video_views propias" on public.video_views for select using (auth.uid() = user_id);
create policy "tasks visibles" on public.tasks for select using (true);
create policy "task_completions propias" on public.task_completions for select using (auth.uid() = user_id);
create policy "ticket_purchases propias" on public.ticket_purchases for select using (auth.uid() = user_id);
create policy "shop_items visibles" on public.shop_items for select using (true);
create policy "redemptions propias" on public.redemptions for select using (auth.uid() = user_id);
create policy "app_settings visibles" on public.app_settings for select using (true);
create policy "raffle_results visibles" on public.raffle_results for select using (true);
create policy "leaderboard_results visibles" on public.leaderboard_results for select using (true);
create policy "webhook_logs solo admin" on public.webhook_logs for select using (
  exists (select 1 from public.profiles p where p.id = auth.uid() and p.role = 'admin')
);
create policy "activity_log visible" on public.activity_log for select using (true);

-- ---------- TRIGGER: crear perfil automáticamente al registrarse ----------

create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer set search_path = public
as $$
begin
  insert into public.profiles (id, username)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'username', split_part(new.email, '@', 1)) || '_' || substr(new.id::text, 1, 4)
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- ---------- HELPER: es admin? ----------

create or replace function public.is_admin()
returns boolean
language sql
security definer set search_path = public
as $$
  select coalesce((select role = 'admin' from public.profiles where id = auth.uid()), false);
$$;

-- ---------- RPC: check-in diario ----------

create or replace function public.claim_daily_checkin()
returns jsonb
language plpgsql
security definer set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_last date;
  v_streak int;
  v_reward int;
  v_username text;
  rewards int[] := array[2,5,8,10,15];
begin
  if v_uid is null then raise exception 'No autenticado'; end if;

  select last_checkin_date, streak_day, username into v_last, v_streak, v_username
  from public.profiles where id = v_uid for update;

  if v_last = current_date then
    raise exception 'Ya reclamaste tu recompensa diaria hoy';
  elsif v_last = current_date - 1 then
    v_streak := (v_streak % 5) + 1;
  else
    v_streak := 1;
  end if;

  v_reward := rewards[v_streak];

  update public.profiles
  set coins = coins + v_reward, period_coins = period_coins + v_reward,
      last_checkin_date = current_date, streak_day = v_streak
  where id = v_uid;

  insert into public.coin_transactions (user_id, amount, type, description)
  values (v_uid, v_reward, 'checkin', 'Recompensa diaria - día ' || v_streak);

  insert into public.activity_log (username, message)
  values (v_username, v_username || ' reclamó su recompensa diaria (+' || v_reward || ' Monedas)');

  return jsonb_build_object('reward', v_reward, 'streak_day', v_streak);
end;
$$;

-- ---------- RPC: ganar moneda por video ----------

create or replace function public.earn_video()
returns jsonb
language plpgsql
security definer set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_username text;
begin
  if v_uid is null then raise exception 'No autenticado'; end if;

  select username into v_username from public.profiles where id = v_uid;

  insert into public.video_views (user_id, coins_earned) values (v_uid, 1);

  update public.profiles set coins = coins + 1, period_coins = period_coins + 1 where id = v_uid;

  insert into public.coin_transactions (user_id, amount, type, description)
  values (v_uid, 1, 'video', 'Video patrocinado completado');

  insert into public.activity_log (username, message)
  values (v_username, v_username || ' vio un video patrocinado (+1 Moneda)');

  return jsonb_build_object('reward', 1);
end;
$$;

-- ---------- RPC: completar tarea ----------

create or replace function public.complete_task(p_task_id integer)
returns jsonb
language plpgsql
security definer set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_username text;
  v_reward integer;
  v_title text;
begin
  if v_uid is null then raise exception 'No autenticado'; end if;

  select reward, title into v_reward, v_title from public.tasks where id = p_task_id and active = true;
  if v_reward is null then raise exception 'Tarea no disponible'; end if;

  if exists (select 1 from public.task_completions where user_id = v_uid and task_id = p_task_id) then
    raise exception 'Ya completaste esta tarea';
  end if;

  select username into v_username from public.profiles where id = v_uid;

  insert into public.task_completions (user_id, task_id) values (v_uid, p_task_id);

  update public.profiles set coins = coins + v_reward, period_coins = period_coins + v_reward where id = v_uid;

  insert into public.coin_transactions (user_id, amount, type, description)
  values (v_uid, v_reward, 'task', v_title);

  insert into public.activity_log (username, message)
  values (v_username, v_username || ' completó "' || v_title || '" (+' || v_reward || ' Monedas)');

  return jsonb_build_object('reward', v_reward);
end;
$$;

-- ---------- RPC: comprar tickets ----------

create or replace function public.buy_tickets(p_qty integer)
returns jsonb
language plpgsql
security definer set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_username text;
  v_cost integer;
  v_balance integer;
begin
  if v_uid is null then raise exception 'No autenticado'; end if;
  if p_qty <= 0 then raise exception 'Cantidad inválida'; end if;

  v_cost := p_qty * 5;

  select coins, username into v_balance, v_username from public.profiles where id = v_uid for update;
  if v_balance < v_cost then raise exception 'Saldo insuficiente de monedas'; end if;

  update public.profiles set coins = coins - v_cost, tickets = tickets + p_qty where id = v_uid;

  insert into public.ticket_purchases (user_id, qty, cost) values (v_uid, p_qty, v_cost);

  insert into public.coin_transactions (user_id, amount, type, description)
  values (v_uid, -v_cost, 'ticket_purchase', p_qty || ' tickets de sorteo');

  insert into public.activity_log (username, message)
  values (v_username, v_username || ' compró ' || p_qty || ' ticket(s) de sorteo');

  return jsonb_build_object('cost', v_cost, 'tickets_bought', p_qty);
end;
$$;

-- ---------- RPC: canjear en tienda ----------

create or replace function public.redeem_shop_item(p_item_id integer)
returns jsonb
language plpgsql
security definer set search_path = public
as $$
declare
  v_uid uuid := auth.uid();
  v_username text;
  v_cost integer;
  v_label text;
  v_balance integer;
begin
  if v_uid is null then raise exception 'No autenticado'; end if;

  select cost, payout_label into v_cost, v_label from public.shop_items where id = p_item_id and active = true;
  if v_cost is null then raise exception 'Recompensa no disponible'; end if;

  select coins, username into v_balance, v_username from public.profiles where id = v_uid for update;
  if v_balance < v_cost then raise exception 'Saldo insuficiente de monedas'; end if;

  update public.profiles set coins = coins - v_cost where id = v_uid;

  insert into public.redemptions (user_id, item_id, cost) values (v_uid, p_item_id, v_cost);

  insert into public.coin_transactions (user_id, amount, type, description)
  values (v_uid, -v_cost, 'redemption', v_label);

  insert into public.activity_log (username, message)
  values (v_username, v_username || ' canjeó ' || v_label);

  return jsonb_build_object('cost', v_cost, 'label', v_label);
end;
$$;

-- ---------- RPC ADMIN: actualizar configuración ----------

create or replace function public.admin_update_settings(
  p_cpm numeric, p_raffle_prize numeric, p_leaderboard_prize numeric, p_raffle_interval integer
)
returns void
language plpgsql
security definer set search_path = public
as $$
begin
  if not public.is_admin() then raise exception 'Solo administradores'; end if;

  update public.app_settings set
    cpm = p_cpm,
    raffle_prize = p_raffle_prize,
    leaderboard_prize = p_leaderboard_prize,
    raffle_interval_seconds = p_raffle_interval,
    raffle_mode = case when p_raffle_interval is null then 'manual' else 'interval' end,
    raffle_ends_at = case when p_raffle_interval is not null then now() + (p_raffle_interval || ' seconds')::interval else null end
  where id = 1;
end;
$$;

-- ---------- RPC ADMIN: realizar sorteo ----------

create or replace function public.admin_draw_raffle()
returns jsonb
language plpgsql
security definer set search_path = public
as $$
declare
  v_winner_id uuid;
  v_winner_username text;
  v_total_tickets integer;
  v_prize numeric;
begin
  if not public.is_admin() then raise exception 'Solo administradores'; end if;

  select coalesce(sum(tickets),0) into v_total_tickets from public.profiles where tickets > 0;
  if v_total_tickets = 0 then
    raise exception 'Nadie ha comprado tickets todavía';
  end if;

  select p.id, p.username into v_winner_id, v_winner_username
  from public.profiles p, unnest(array_fill(1, array[p.tickets])) as ticket
  where p.tickets > 0
  order by random()
  limit 1;

  select raffle_prize into v_prize from public.app_settings where id = 1;

  insert into public.raffle_results (winner_id, winner_username, prize, total_tickets)
  values (v_winner_id, v_winner_username, v_prize, v_total_tickets);

  update public.profiles set tickets = 0;

  update public.app_settings set raffle_ends_at =
    case when raffle_mode = 'interval' then now() + (raffle_interval_seconds || ' seconds')::interval else null end
  where id = 1;

  insert into public.activity_log (username, message)
  values (v_winner_username, '🎉 ¡' || v_winner_username || ' ganó el sorteo de $' || v_prize || ' USD!');

  return jsonb_build_object('winner', v_winner_username, 'prize', v_prize, 'total_tickets', v_total_tickets);
end;
$$;

-- ---------- RPC ADMIN: cerrar tabla de clasificación ----------

create or replace function public.admin_close_leaderboard()
returns jsonb
language plpgsql
security definer set search_path = public
as $$
declare
  v_prize numeric;
  v_results jsonb;
begin
  if not public.is_admin() then raise exception 'Solo administradores'; end if;

  select leaderboard_prize into v_prize from public.app_settings where id = 1;

  select coalesce(jsonb_agg(row), '[]'::jsonb) into v_results from (
    select username,
           period_coins,
           round(v_prize * (case rank
             when 1 then 0.53
             when 2 then 0.30
             when 3 then 0.17
             else 0 end), 2) as prize
    from (
      select username, period_coins, row_number() over (order by period_coins desc) as rank
      from public.profiles where period_coins > 0
    ) ranked
    where rank <= 3
  ) row;

  insert into public.leaderboard_results (results) values (v_results);

  update public.profiles set period_coins = 0;
  update public.app_settings set leaderboard_ends_at = now() + interval '7 days' where id = 1;

  insert into public.activity_log (username, message)
  values ('EarnVolt', '📊 Tabla de clasificación cerrada. Fondo de $' || v_prize || ' USD repartido al Top 3.');

  return v_results;
end;
$$;

-- ---------- RPC ADMIN: simular webhook de red de anuncios ----------

create or replace function public.simulate_webhook(p_username text, p_coins integer, p_network text)
returns jsonb
language plpgsql
security definer set search_path = public
as $$
declare
  v_uid uuid;
begin
  if not public.is_admin() then raise exception 'Solo administradores'; end if;

  select id into v_uid from public.profiles where username = p_username;
  if v_uid is null then
    insert into public.webhook_logs (network, target_username, coins, status)
    values (p_network, p_username, p_coins, 'error: usuario no encontrado');
    raise exception 'Usuario % no encontrado', p_username;
  end if;

  update public.profiles set coins = coins + p_coins, period_coins = period_coins + p_coins where id = v_uid;

  insert into public.coin_transactions (user_id, amount, type, description)
  values (v_uid, p_coins, 'webhook', 'Postback de ' || p_network);

  insert into public.webhook_logs (network, target_username, coins, status)
  values (p_network, p_username, p_coins, 'acreditado');

  insert into public.activity_log (username, message)
  values (p_username, 'Postback de ' || p_network || ' acreditó ' || p_coins || ' monedas a ' || p_username);

  return jsonb_build_object('ok', true, 'username', p_username, 'coins', p_coins);
end;
$$;

-- ---------- RPC ADMIN: resetear datos de demo ----------

create or replace function public.admin_reset_data()
returns void
language plpgsql
security definer set search_path = public
as $$
begin
  if not public.is_admin() then raise exception 'Solo administradores'; end if;

  truncate table public.video_views, public.task_completions, public.ticket_purchases,
    public.redemptions, public.coin_transactions, public.activity_log,
    public.raffle_results, public.leaderboard_results, public.webhook_logs restart identity;

  update public.profiles set coins = 10, period_coins = 0, tickets = 0, streak_day = 0, last_checkin_date = null
  where role = 'user';
end;
$$;

-- ---------- REALTIME ----------

alter publication supabase_realtime add table public.profiles;
alter publication supabase_realtime add table public.activity_log;
