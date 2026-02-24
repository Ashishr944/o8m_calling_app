create extension if not exists pgcrypto;

create table if not exists platform_config (
  id integer primary key default 1,
  platform_cut_percent numeric not null default 0.2
);

insert into platform_config (id, platform_cut_percent)
values (1, 0.2)
on conflict (id) do nothing;

create table if not exists users (
  id uuid primary key,
  email text,
  name text,
  role text check (role in ('caller', 'host')) not null,
  wallet_balance numeric not null default 0,
  fcm_token text,
  fcm_updated_at timestamptz,
  created_at timestamptz not null default now()
);

create table if not exists host_profiles (
  host_id uuid primary key references users(id) on delete cascade,
  text_rate numeric not null default 0,
  audio_rate numeric not null default 0,
  video_rate numeric not null default 0,
  is_online boolean not null default false,
  earnings numeric not null default 0
);

create table if not exists messages (
  id uuid primary key default gen_random_uuid(),
  from_id uuid not null references users(id) on delete cascade,
  to_id uuid not null references users(id) on delete cascade,
  chat_id text not null,
  text text not null,
  created_at timestamptz not null default now()
);

create table if not exists call_sessions (
  id uuid primary key default gen_random_uuid(),
  caller_id uuid not null references users(id) on delete cascade,
  host_id uuid not null references users(id) on delete cascade,
  type text check (type in ('audio', 'video')) not null,
  room_name text not null,
  started_at timestamptz not null default now(),
  is_active boolean not null default true,
  total_minutes integer not null default 0,
  rate_per_minute numeric not null,
  estimated_seconds_left integer,
  estimate_updated_at timestamptz,
  low_balance_warning boolean not null default false,
  ended_at timestamptz,
  ended_reason text,
  ended_by uuid
);

create table if not exists ledger (
  id uuid primary key default gen_random_uuid(),
  caller_id uuid not null references users(id) on delete cascade,
  host_id uuid not null references users(id) on delete cascade,
  type text check (type in ('text', 'audio', 'video')) not null,
  amount_charged numeric not null,
  platform_cut numeric not null,
  host_earned numeric not null,
  timestamp timestamptz not null default now()
);

alter table users enable row level security;
alter table host_profiles enable row level security;
alter table messages enable row level security;
alter table call_sessions enable row level security;
alter table ledger enable row level security;
alter table platform_config enable row level security;

create policy "Users can read own profile" on users
  for select using (auth.uid() = id);

create policy "Users cannot directly update wallet" on users
  for update using (auth.uid() = id) with check (wallet_balance = (select wallet_balance from users where id = auth.uid()));

create policy "Hosts can update their profiles" on host_profiles
  for update using (auth.uid() = host_id) with check (earnings = (select earnings from host_profiles where host_id = auth.uid()));

create policy "Anyone can read host profiles" on host_profiles
  for select using (true);

create policy "Participants can read messages" on messages
  for select using (auth.uid() = from_id or auth.uid() = to_id);

create policy "Participants can read call sessions" on call_sessions
  for select using (auth.uid() = caller_id or auth.uid() = host_id);

create policy "No direct ledger access" on ledger
  for select using (false);

create policy "Read platform config" on platform_config
  for select using (true);

create or replace function create_user_profile(role_input text, name_input text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  insert into users (id, email, name, role)
  values (auth.uid(), auth.email(), name_input, role_input)
  on conflict (id) do nothing;

  if role_input = 'host' then
    insert into host_profiles (host_id, text_rate, audio_rate, video_rate, is_online, earnings)
    values (auth.uid(), 5, 10, 15, false, 0)
    on conflict (host_id) do nothing;
  end if;
end;
$$;

create or replace function update_fcm_token(token_input text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  update users set fcm_token = token_input, fcm_updated_at = now()
  where id = auth.uid();
end;
$$;

create or replace function add_balance(amount_input numeric)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  if amount_input <= 0 then
    raise exception 'Invalid amount';
  end if;

  update users set wallet_balance = wallet_balance + amount_input
  where id = auth.uid();
end;
$$;

create or replace function send_message_paid(host_id_input uuid, text_input text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  caller_balance numeric;
  rate numeric;
  platform_cut_percent numeric;
  platform_cut numeric;
  host_earned numeric;
  chat_id text;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  select text_rate into rate from host_profiles where host_id = host_id_input;
  if rate is null or rate <= 0 then
    raise exception 'Text rate not set';
  end if;

  select wallet_balance into caller_balance from users where id = auth.uid();
  if caller_balance < rate then
    raise exception 'Insufficient balance';
  end if;

  select platform_cut_percent into platform_cut_percent from platform_config where id = 1;
  platform_cut := rate * platform_cut_percent;
  host_earned := rate - platform_cut;
  chat_id := auth.uid()::text || '_' || host_id_input::text;

  update users set wallet_balance = wallet_balance - rate where id = auth.uid();
  update host_profiles set earnings = earnings + host_earned where host_id = host_id_input;

  insert into ledger (caller_id, host_id, type, amount_charged, platform_cut, host_earned)
  values (auth.uid(), host_id_input, 'text', rate, platform_cut, host_earned);

  insert into messages (from_id, to_id, chat_id, text)
  values (auth.uid(), host_id_input, chat_id, text_input);
end;
$$;

create or replace function start_call(host_id_input uuid, type_input text)
returns json
language plpgsql
security definer
set search_path = public
as $$
declare
  rate numeric;
  caller_balance numeric;
  call_id uuid;
  estimated_seconds_left integer;
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  if type_input not in ('audio', 'video') then
    raise exception 'Invalid call type';
  end if;

  if type_input = 'video' then
    select video_rate into rate from host_profiles where host_id = host_id_input;
  else
    select audio_rate into rate from host_profiles where host_id = host_id_input;
  end if;

  if rate is null or rate <= 0 then
    raise exception 'Rate not set';
  end if;

  select wallet_balance into caller_balance from users where id = auth.uid();
  if caller_balance < rate then
    raise exception 'Insufficient balance for 1 minute';
  end if;

  estimated_seconds_left := floor((caller_balance / rate) * 60);

  insert into call_sessions (caller_id, host_id, type, room_name, rate_per_minute, estimated_seconds_left, estimate_updated_at, low_balance_warning)
  values (auth.uid(), host_id_input, type_input, gen_random_uuid()::text, rate, estimated_seconds_left, now(), estimated_seconds_left <= 60)
  returning id into call_id;

  update call_sessions set room_name = call_id::text where id = call_id;

  return json_build_object('call_id', call_id::text);
end;
$$;

create or replace function end_call(call_id_input uuid)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'Not authenticated';
  end if;

  update call_sessions
  set is_active = false, ended_at = now(), ended_reason = 'manual', ended_by = auth.uid()
  where id = call_id_input and (caller_id = auth.uid() or host_id = auth.uid());
end;
$$;

create or replace function bill_active_calls()
returns table(call_id uuid, host_id uuid, ended_reason text)
language plpgsql
security definer
set search_path = public
as $$
declare
  r record;
  platform_cut_percent numeric;
  platform_cut numeric;
  host_earned numeric;
  next_balance numeric;
  estimated_seconds_left integer;
begin
  select platform_cut_percent into platform_cut_percent from platform_config where id = 1;

  for r in select * from call_sessions where is_active = true loop
    if r.type = 'video' then
      select video_rate into r.rate_per_minute from host_profiles where host_id = r.host_id;
    else
      select audio_rate into r.rate_per_minute from host_profiles where host_id = r.host_id;
    end if;

    select wallet_balance into next_balance from users where id = r.caller_id;
    if next_balance < r.rate_per_minute then
      update call_sessions set is_active = false, ended_at = now(), ended_reason = 'insufficient_balance', ended_by = null, low_balance_warning = true
      where id = r.id;
      call_id := r.id;
      host_id := r.host_id;
      ended_reason := 'insufficient_balance';
      return next;
      continue;
    end if;

    platform_cut := r.rate_per_minute * platform_cut_percent;
    host_earned := r.rate_per_minute - platform_cut;
    next_balance := next_balance - r.rate_per_minute;
    estimated_seconds_left := floor((next_balance / r.rate_per_minute) * 60);

    update users set wallet_balance = next_balance where id = r.caller_id;
    update host_profiles set earnings = earnings + host_earned where host_id = r.host_id;
    update call_sessions set
      total_minutes = total_minutes + 1,
      low_balance_warning = estimated_seconds_left <= 60,
      estimated_seconds_left = estimated_seconds_left,
      estimate_updated_at = now()
    where id = r.id;

    insert into ledger (caller_id, host_id, type, amount_charged, platform_cut, host_earned)
    values (r.caller_id, r.host_id, r.type, r.rate_per_minute, platform_cut, host_earned);
  end loop;
end;
$$;
