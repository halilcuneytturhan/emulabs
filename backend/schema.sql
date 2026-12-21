-- EmuLabs — online şeması (Supabase / PostgreSQL)
-- Supabase panelinde: SQL Editor -> New query -> bu dosyanın TAMAMINI yapıştır -> Run.
-- Tekrar çalıştırmak güvenlidir (idempotent).
--
-- Güvenlik: tüm tablolarda RLS açık ve doğrudan yazma izni YOK. İstemci yalnızca
-- aşağıdaki RPC fonksiyonlarını çağırır; kullanıcı kimliği auth.uid()'den gelir.

-- ============================================================ Tablolar

create table if not exists public.players (
  id          uuid primary key,
  name        text not null default 'Emuci' check (char_length(name) between 1 and 20),
  look        int  not null default 0 check (look between 0 and 63),
  trophies    int  not null default 0 check (trophies between 0 and 100000),
  updated_at  timestamptz not null default now()
);
-- Moderasyon: gizlenen oyuncu liderlikte/klanda görünmez, adı "Emuci" olur.
alter table public.players add column if not exists hidden boolean not null default false;
alter table public.players add column if not exists trophy_at timestamptz not null default now();
-- Haftalık sıralama: o hafta (pazartesi 00:00 UTC) kazanılan kupa.
alter table public.players add column if not exists week_start date;
alter table public.players add column if not exists week_gain int not null default 0;
create index if not exists players_week on public.players(week_start, week_gain desc);

-- Oyuncu şikayetleri (Apple 1.2 / Google UGC kuralı). Supabase panelinden incelenir.
create table if not exists public.reports (
  id          bigserial primary key,
  reporter    uuid not null,
  reported    uuid not null,
  reason      text not null check (char_length(reason) between 1 and 40),
  name_seen   text,
  created_at  timestamptz not null default now(),
  unique (reporter, reported)
);

create table if not exists public.clans (
  id          uuid primary key default gen_random_uuid(),
  code        text not null unique,
  name        text not null check (char_length(name) between 3 and 18),
  tag         text not null check (char_length(tag) between 2 and 4),
  icon        text not null default 'shield',
  color       text not null default 'f27bb0',
  owner       uuid not null,
  created_at  timestamptz not null default now()
);

-- Bir oyuncu en fazla bir klanda olabilir (primary key = player_id).
create table if not exists public.clan_members (
  player_id   uuid primary key,
  clan_id     uuid not null references public.clans(id) on delete cascade,
  joined_at   timestamptz not null default now()
);
create index if not exists clan_members_clan_idx on public.clan_members(clan_id);

create table if not exists public.rooms (
  id          uuid primary key default gen_random_uuid(),
  code        text not null unique,
  host        uuid not null,
  mode        text not null check (mode in ('online', 'friends')),
  status      text not null default 'waiting' check (status in ('waiting', 'playing', 'done')),
  games       text[] not null default '{}',
  created_at  timestamptz not null default now(),
  started_at  timestamptz
);

create table if not exists public.room_players (
  room_id     uuid not null references public.rooms(id) on delete cascade,
  player_id   uuid not null,
  name        text not null,
  look        int  not null default 0,
  finished    boolean not null default false,
  wins        int  not null default 0,
  total_time  real not null default 0,
  joined_at   timestamptz not null default now(),
  primary key (room_id, player_id)
);

alter table public.players       enable row level security;
alter table public.clans         enable row level security;
alter table public.clan_members  enable row level security;
alter table public.rooms         enable row level security;
alter table public.room_players  enable row level security;
alter table public.reports       enable row level security;

-- Liderlik tablosu için oyuncu adı/kupası herkese okunur; yazma yalnızca RPC ile.
-- Tablolara doğrudan erişim yok (okuma dahil); her şey RPC ile.
drop policy if exists players_read on public.players;

revoke all on public.players, public.clans, public.clan_members, public.rooms, public.room_players,
  public.reports from anon, authenticated;
revoke all on sequence public.reports_id_seq from anon, authenticated;

-- ============================================================ Yardımcılar

create or replace function public._code(n int) returns text
language plpgsql as $$
declare
  chars constant text := 'ABCDEFGHJKLMNPRSTUVYZ23456789';
  out text := '';
begin
  for i in 1..n loop
    out := out || substr(chars, 1 + floor(random() * length(chars))::int, 1);
  end loop;
  return out;
end $$;

create or replace function public._me() returns uuid
language plpgsql stable as $$
declare uid uuid := auth.uid();
begin
  if uid is null then
    raise exception 'oturum yok';
  end if;
  return uid;
end $$;

-- Uygunsuz ad filtresi (oyuncu adı, klan adı/etiketi). Uygunsuzsa null döner.
create or replace function public._clean_name(p text, maxlen int) returns text
language plpgsql immutable as $$
declare
  t text := left(trim(regexp_replace(coalesce(p, ''), '[[:cntrl:]]', '', 'g')), maxlen);
  k text;
  w text;
  -- Ad içinde herhangi bir yerde geçerse reddedilir
  inside constant text[] := array[
    'orospu','oruspu','amcık','amcik','amına','amina','yarrak','pezevenk','kahpe',
    'siktir','sikiş','sikis','sikerim','fuck','bitch','cunt','pussy','nigg','whore',
    'porn','hitler','fetö','feto',
    -- İngilizce ve İspanyolca
    'asshole','bastard','retard','motherf','mierda','pendejo','cabron','maricon','culero',
    'gilipolla','hijodeput','joder','verga','chinga'];
  -- Adın kendisi buysa ya da bununla başlıyorsa (kısa kelimeler, yanlış pozitif olmasın)
  head constant text[] := array[
    'amk','aq','piç','pic','sik','göt','got','ibne','gavat','taşak','tasak','yarak',
    'shit','dick','fag','slut','sex','seks','nazi','isid','işid','pkk','admin','moderat',
    'rape','puta','puto','polla','zorra','coño','cono','culo','perra'];
begin
  if t = '' then return null; end if;
  k := lower(translate(t, '013457@$!', 'oieastasi'));
  k := regexp_replace(k, '[^a-zçğıöşü]', '', 'g');
  k := regexp_replace(k, '(.)\1+', '\1', 'g');
  foreach w in array inside loop
    if position(w in k) > 0 then return null; end if;
  end loop;
  foreach w in array head loop
    if k = w or (k like w || '%' and length(k) <= length(w) + 2) then return null; end if;
  end loop;
  return t;
end $$;

-- ============================================================ Oyuncu

create or replace function public._week() returns date
language sql stable as $$ select date_trunc('week', now() at time zone 'utc')::date $$;

create or replace function public.upsert_player(p_name text, p_look int, p_trophies int)
returns public.players
language plpgsql security definer set search_path = public as $$
declare me uuid := public._me(); r public.players; prev public.players; t int; gain int;
begin
  -- Kupa hilesine karşı: istemcinin söylediği kupa doğrudan yazılmaz. İlk kayıtta en
  -- fazla 300; sonra 60 sn'de bir artış, son artıştan beri geçen her 3 dakika (en kısa parti)
  -- için +30, en az 30 en çok 300. Böylece botlarla üst üste oynanan partiler de sayılır.
  select * into prev from public.players where id = me;
  t := greatest(0, least(coalesce(p_trophies, 0), 100000));
  if prev.id is null then
    t := least(t, 300);
  elsif t > prev.trophies then
    if now() - prev.trophy_at < interval '60 seconds' then
      t := prev.trophies;
    else
      t := least(t, prev.trophies + 30 * least(10, greatest(1, floor(extract(epoch from now() - prev.trophy_at) / 180)))::int);
    end if;
  end if;
  gain := case when prev.id is null then least(t, 30) else greatest(0, t - prev.trophies) end;
  insert into public.players(id, name, look, trophies, trophy_at, week_start, week_gain)
  values (me, coalesce(public._clean_name(p_name, 20), 'Emuci'),
          greatest(0, least(coalesce(p_look, 0), 63)), t, now(), public._week(), gain)
  on conflict (id) do update
    set name = case when players.hidden then 'Emuci' else excluded.name end,
        look = excluded.look, trophies = excluded.trophies, updated_at = now(),
        trophy_at = case when excluded.trophies > players.trophies then now() else players.trophy_at end,
        week_gain = gain + case when players.week_start = public._week() then players.week_gain else 0 end,
        week_start = public._week()
  returning * into r;
  return r;
end $$;

drop function if exists public.leaderboard();
create or replace function public.leaderboard()
returns table(id uuid, name text, look int, trophies int)
language sql security definer set search_path = public as $$
  select id, name, look, trophies from public.players
  where not hidden
  order by trophies desc, updated_at desc limit 20;
$$;

-- Bu haftanın ilk 20'si, oyuncunun kendi sırası ve sıfırlanmaya kalan saniye.
create or replace function public.weekly_leaderboard() returns jsonb
language sql stable security definer set search_path = public as $$
  with w as (
    select id, name, look, week_gain as trophies,
           row_number() over (order by week_gain desc, trophy_at) as rank
    from public.players
    where not hidden and week_start = public._week() and week_gain > 0
  )
  select jsonb_build_object(
    'rows', coalesce((select jsonb_agg(to_jsonb(w) order by w.rank) from w where w.rank <= 20), '[]'::jsonb),
    'me', (select jsonb_build_object('rank', w.rank, 'trophies', w.trophies) from w where w.id = auth.uid()),
    'secs', extract(epoch from (public._week() + 7)::timestamp - (now() at time zone 'utc'))::int);
$$;

-- ============================================================ Klan

create or replace function public._clan_json(p_clan uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'id', c.id, 'code', c.code, 'name', c.name, 'tag', c.tag,
    'icon', c.icon, 'color', c.color, 'owner', c.owner,
    'members', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', p.id, 'name', p.name, 'look', p.look, 'trophies', p.trophies)
             order by p.trophies desc)
      from public.clan_members m join public.players p on p.id = m.player_id
      where m.clan_id = c.id and not p.hidden), '[]'::jsonb),
    'trophies', coalesce((
      select sum(p.trophies) from public.clan_members m
      join public.players p on p.id = m.player_id where m.clan_id = c.id), 0))
  from public.clans c where c.id = p_clan;
$$;

create or replace function public.create_clan(
  p_name text, p_tag text, p_icon text, p_color text)
returns jsonb
language plpgsql security definer set search_path = public as $$
declare me uuid := public._me(); cid uuid; tries int := 0; c text;
  nm text := public._clean_name(p_name, 18); tg text := upper(public._clean_name(p_tag, 4));
begin
  if nm is null or char_length(nm) < 3 or tg is null or char_length(tg) < 2 then
    raise exception 'bu klan adı kullanılamaz';
  end if;
  if coalesce(p_icon, '') !~ '^[a-z_]{1,16}$' then p_icon := 'shield'; end if;
  if coalesce(p_color, '') !~ '^[0-9a-fA-F]{6}$' then p_color := 'f27bb0'; end if;
  if exists (select 1 from public.clan_members where player_id = me) then
    raise exception 'zaten bir klandasın';
  end if;
  loop
    c := public._code(6);
    begin
      insert into public.clans(code, name, tag, icon, color, owner)
      values (c, nm, tg, p_icon, p_color, me)
      returning id into cid;
      exit;
    exception when unique_violation then
      tries := tries + 1;
      if tries > 8 then raise; end if;
    end;
  end loop;
  insert into public.clan_members(player_id, clan_id) values (me, cid);
  return public._clan_json(cid);
end $$;

create or replace function public.join_clan(p_code text) returns jsonb
language plpgsql security definer set search_path = public as $$
declare me uuid := public._me(); cid uuid;
begin
  select id into cid from public.clans where code = upper(trim(p_code));
  if cid is null then raise exception 'klan bulunamadı'; end if;
  if exists (select 1 from public.clan_members where player_id = me) then
    raise exception 'zaten bir klandasın';
  end if;
  if (select count(*) from public.clan_members where clan_id = cid) >= 30 then
    raise exception 'klan dolu';
  end if;
  insert into public.clan_members(player_id, clan_id) values (me, cid);
  return public._clan_json(cid);
end $$;

create or replace function public.my_clan() returns jsonb
language plpgsql security definer set search_path = public as $$
declare me uuid := public._me(); cid uuid;
begin
  select clan_id into cid from public.clan_members where player_id = me;
  if cid is null then return null; end if;
  return public._clan_json(cid);
end $$;

-- Üye ayrılır; son üye ayrılınca klan silinir; lider ayrılırsa liderlik devredilir.
create or replace function public.leave_clan() returns void
language plpgsql security definer set search_path = public as $$
declare me uuid := public._me(); cid uuid; nxt uuid;
begin
  select clan_id into cid from public.clan_members where player_id = me;
  if cid is null then return; end if;
  delete from public.clan_members where player_id = me;
  select player_id into nxt from public.clan_members
    where clan_id = cid order by joined_at limit 1;
  if nxt is null then
    delete from public.clans where id = cid;
  else
    update public.clans set owner = nxt where id = cid and owner = me;
  end if;
end $$;

-- ============================================================ Oda / eşleşme

create or replace function public._room_json(p_room uuid) returns jsonb
language sql stable security definer set search_path = public as $$
  select jsonb_build_object(
    'id', r.id, 'code', r.code, 'host', r.host, 'mode', r.mode,
    'status', r.status, 'games', to_jsonb(r.games),
    'players', coalesce((
      select jsonb_agg(jsonb_build_object(
               'id', rp.player_id, 'name', rp.name, 'look', rp.look,
               'finished', rp.finished, 'wins', rp.wins, 'time', rp.total_time)
             order by rp.joined_at)
      from public.room_players rp where rp.room_id = r.id), '[]'::jsonb))
  from public.rooms r where r.id = p_room;
$$;

create or replace function public._enter_room(p_room uuid, p_name text, p_look int)
returns void
language plpgsql security definer set search_path = public as $$
declare me uuid := public._me();
begin
  -- Başka açık odalardan çık
  delete from public.room_players rp using public.rooms r
   where rp.player_id = me and rp.room_id = r.id and r.status <> 'done' and r.id <> p_room;
  insert into public.room_players(room_id, player_id, name, look)
  values (p_room, me, coalesce((select 'Emuci' from public.players where id = me and hidden),
                                public._clean_name(p_name, 20), 'Emuci'),
          greatest(0, least(coalesce(p_look, 0), 63)))
  on conflict (room_id, player_id) do update set name = excluded.name, look = excluded.look;
end $$;

create or replace function public.create_room(p_name text, p_look int, p_mode text)
returns jsonb
language plpgsql security definer set search_path = public as $$
declare me uuid := public._me(); rid uuid; tries int := 0;
begin
  -- Eski odaları temizle
  delete from public.rooms where created_at < now() - interval '3 hours';
  loop
    begin
      insert into public.rooms(code, host, mode)
      values (public._code(5), me, case when p_mode = 'online' then 'online' else 'friends' end)
      returning id into rid;
      exit;
    exception when unique_violation then
      tries := tries + 1;
      if tries > 8 then raise; end if;
    end;
  end loop;
  perform public._enter_room(rid, p_name, p_look);
  return public._room_json(rid);
end $$;

create or replace function public.join_room(p_code text, p_name text, p_look int)
returns jsonb
language plpgsql security definer set search_path = public as $$
declare rid uuid; st text;
begin
  perform public._me();
  select id, status into rid, st from public.rooms where code = upper(trim(p_code));
  if rid is null then raise exception 'oda bulunamadı'; end if;
  if st <> 'waiting' then raise exception 'oyun başlamış'; end if;
  if (select count(*) from public.room_players where room_id = rid) >= 4
     and not exists (select 1 from public.room_players
                     where room_id = rid and player_id = auth.uid()) then
    raise exception 'oda dolu';
  end if;
  perform public._enter_room(rid, p_name, p_look);
  return public._room_json(rid);
end $$;

-- Hızlı eşleşme: bekleyen online odaya gir, yoksa yeni oda aç.
create or replace function public.quick_match(p_name text, p_look int) returns jsonb
language plpgsql security definer set search_path = public as $$
declare rid uuid;
begin
  perform public._me();
  select r.id into rid from public.rooms r
   where r.mode = 'online' and r.status = 'waiting'
     and r.created_at > now() - interval '2 minutes'
     and (select count(*) from public.room_players where room_id = r.id) < 4
   order by r.created_at limit 1
   for update skip locked;
  if rid is null then
    return public.create_room(p_name, p_look, 'online');
  end if;
  perform public._enter_room(rid, p_name, p_look);
  return public._room_json(rid);
end $$;

create or replace function public.room_state(p_room uuid) returns jsonb
language plpgsql security definer set search_path = public as $$
begin
  if not exists (select 1 from public.room_players
                 where room_id = p_room and player_id = public._me()) then
    raise exception 'bu odada değilsin';
  end if;
  return public._room_json(p_room);
end $$;

create or replace function public.leave_room(p_room uuid) returns void
language plpgsql security definer set search_path = public as $$
declare me uuid := public._me(); nxt uuid;
begin
  delete from public.room_players where room_id = p_room and player_id = me;
  select player_id into nxt from public.room_players
    where room_id = p_room order by joined_at limit 1;
  if nxt is null then
    delete from public.rooms where id = p_room;
  else
    update public.rooms set host = nxt where id = p_room and host = me;
  end if;
end $$;

-- Yalnızca oda sahibi başlatır; oyun listesini sunucuda saklar (herkes aynısını oynar).
create or replace function public.start_room(p_room uuid, p_games text[]) returns jsonb
language plpgsql security definer set search_path = public as $$
declare me uuid := public._me();
begin
  if coalesce(array_length(p_games, 1), 0) <> 3
     or exists (select 1 from unnest(p_games) g where g !~ '^[a-z_]{1,24}$') then
    raise exception 'geçersiz oyun listesi';
  end if;
  update public.rooms
     set status = 'playing', games = p_games, started_at = now()
   where id = p_room and host = me and status = 'waiting';
  if not found then raise exception 'başlatılamadı'; end if;
  return public._room_json(p_room);
end $$;

-- Her oyuncu kendi parti sonucunu gönderir (herkes aynı 3 oyunu oynar, sonuçlar kıyaslanır).
create or replace function public.submit_result(p_room uuid, p_wins int, p_time real)
returns jsonb
language plpgsql security definer set search_path = public as $$
declare me uuid := public._me();
begin
  update public.room_players
     set finished = true, wins = greatest(0, least(p_wins, 3)),
         total_time = greatest(0, least(p_time, 3600))
   where room_id = p_room and player_id = me;
  if not found then raise exception 'bu odada değilsin'; end if;
  if not exists (select 1 from public.room_players where room_id = p_room and not finished) then
    update public.rooms set status = 'done' where id = p_room;
  end if;
  return public._room_json(p_room);
end $$;

-- ============================================================ Şikayet / veri silme

create or replace function public.report_player(p_player uuid, p_reason text, p_name text)
returns void
language plpgsql security definer set search_path = public as $$
declare me uuid := public._me();
begin
  if p_player is null or p_player = me then return; end if;
  if (select count(*) from public.reports
      where reporter = me and created_at > now() - interval '1 day') >= 20 then
    raise exception 'çok fazla şikayet';
  end if;
  insert into public.reports(reporter, reported, reason, name_seen)
  values (me, p_player, left(coalesce(nullif(trim(p_reason), ''), 'uygunsuz ad'), 40), left(p_name, 40))
  on conflict (reporter, reported) do nothing;
  -- 3 farklı oyuncu şikayet ederse otomatik gizle (sonra panelden incelenir).
  if (select count(distinct reporter) from public.reports where reported = p_player) >= 3 then
    update public.players set hidden = true, name = 'Emuci' where id = p_player;
    update public.room_players set name = 'Emuci' where player_id = p_player;
  end if;
end $$;

-- Hesabı ve sunucudaki tüm verileri sil (Apple 5.1.1(v), Google veri silme şartı).
create or replace function public.delete_my_data() returns void
language plpgsql security definer set search_path = public as $$
declare me uuid := public._me(); r record;
begin
  perform public.leave_clan();
  for r in select room_id from public.room_players where player_id = me loop
    perform public.leave_room(r.room_id);
  end loop;
  delete from public.reports where reporter = me or reported = me;
  delete from public.players where id = me;
  delete from auth.users where id = me;
end $$;

-- ============================================================ İzinler

-- Yardımcı fonksiyonlar dışarıdan çağrılamaz (aksi halde oda kontrolleri atlanabilir).
revoke all on function
  public._week(), public._code(int), public._me(), public._clean_name(text, int),
  public._clan_json(uuid), public._room_json(uuid), public._enter_room(uuid, text, int)
  from public, anon, authenticated;

revoke all on function
  public.upsert_player(text, int, int), public.leaderboard(), public.weekly_leaderboard(),
  public.create_clan(text, text, text, text), public.join_clan(text),
  public.my_clan(), public.leave_clan(),
  public.create_room(text, int, text), public.join_room(text, text, int),
  public.quick_match(text, int), public.room_state(uuid), public.leave_room(uuid),
  public.start_room(uuid, text[]), public.submit_result(uuid, int, real),
  public.report_player(uuid, text, text), public.delete_my_data()
  from public, anon;

grant execute on function
  public.upsert_player(text, int, int), public.leaderboard(), public.weekly_leaderboard(),
  public.create_clan(text, text, text, text), public.join_clan(text),
  public.my_clan(), public.leave_clan(),
  public.create_room(text, int, text), public.join_room(text, text, int),
  public.quick_match(text, int), public.room_state(uuid), public.leave_room(uuid),
  public.start_room(uuid, text[]), public.submit_result(uuid, int, real),
  public.report_player(uuid, text, text), public.delete_my_data()
  to authenticated;
