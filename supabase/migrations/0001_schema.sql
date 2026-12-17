-- Meu Foco: esquema inicial do banco (Supabase / PostgreSQL)
-- Cada usuário só vê e altera os próprios dados (Row Level Security).

create type area as enum ('pessoal', 'academico', 'trabalho');

-- Configurações do usuário (1 linha por usuário)
create table public.settings (
  user_id        uuid primary key references auth.users(id) on delete cascade,
  display_name   text,
  daily_limit_min int  not null default 30 check (daily_limit_min between 5 and 240),
  pause_seconds  int  not null default 10 check (pause_seconds between 3 and 30),
  bedtime_enabled boolean not null default true,
  bedtime_start  time not null default '22:30',
  bedtime_end    time not null default '07:00',
  onboarded      boolean not null default false,
  created_at     timestamptz not null default now()
);

-- Tarefas
create table public.tasks (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title       text not null check (length(title) between 1 and 200),
  area        area not null default 'pessoal',
  due_date    date not null default current_date,
  due_time    time,
  blocks      int  not null default 1 check (blocks between 1 and 8),
  plan_when   text,
  plan_then   text,
  is_priority boolean not null default false,
  done        boolean not null default false,
  created_at  timestamptz not null default now()
);
create index tasks_user_date on public.tasks (user_id, due_date);

-- Hobbies (alternativas às redes)
create table public.hobbies (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null default auth.uid() references auth.users(id) on delete cascade,
  kind       text not null default 'Leitura',
  name       text not null check (length(name) between 1 and 120),
  next_step  text,
  created_at timestamptz not null default now()
);

-- Apps monitorados/bloqueados
create table public.blocked_apps (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  package     text not null,            -- ex.: com.instagram.android
  label       text not null,            -- ex.: Instagram
  enabled     boolean not null default true,
  own_limit_min int check (own_limit_min is null or own_limit_min between 5 and 240),
  unique (user_id, package)
);

-- Blocos de foco concluídos (cada um = 1 folha da planta)
create table public.focus_sessions (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  task_id     uuid references public.tasks(id) on delete set null,
  started_at  timestamptz not null,
  minutes     int not null check (minutes between 1 and 180),
  completed   boolean not null default true
);
create index focus_user_started on public.focus_sessions (user_id, started_at);

-- Pausas conscientes: cada vez que tentou abrir uma rede
create table public.urge_events (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null default auth.uid() references auth.users(id) on delete cascade,
  app_label   text not null,
  outcome     text not null check (outcome in ('back_to_focus', 'hobby', 'opened')),
  hobby_id    uuid references public.hobbies(id) on delete set null,
  created_at  timestamptz not null default now()
);

-- Minutos de uso de redes por dia e app (enviado pelo celular)
create table public.usage_daily (
  user_id   uuid not null default auth.uid() references auth.users(id) on delete cascade,
  day       date not null,
  app_label text not null,
  minutes   int  not null check (minutes >= 0),
  opens     int  not null default 0,
  primary key (user_id, day, app_label)
);

-- RLS: cada tabela só para o dono
do $$
declare t text;
begin
  foreach t in array array['settings','tasks','hobbies','blocked_apps','focus_sessions','urge_events','usage_daily'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('create policy "own rows" on public.%I for all using (user_id = auth.uid()) with check (user_id = auth.uid())', t);
  end loop;
end $$;

-- Cria as configurações e apps padrão quando alguém se cadastra
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.settings (user_id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1)));
  insert into public.blocked_apps (user_id, package, label, enabled) values
    (new.id, 'com.instagram.android', 'Instagram', true),
    (new.id, 'com.zhiliaoapp.musically', 'TikTok', true),
    (new.id, 'com.google.android.youtube', 'YouTube', true),
    (new.id, 'com.twitter.android', 'X / Twitter', false),
    (new.id, 'com.facebook.katana', 'Facebook', false);
  return new;
end $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Resumo de progresso: folhas, sequência e uso
create view public.progress_summary with (security_invoker = true) as
select
  s.user_id,
  (select count(*) from public.focus_sessions f where f.user_id = s.user_id and f.completed)
    + (select count(*) from public.urge_events u where u.user_id = s.user_id and u.outcome = 'hobby') as leaves,
  (select coalesce(sum(minutes), 0) from public.usage_daily d where d.user_id = s.user_id and d.day = current_date) as social_min_today,
  s.daily_limit_min
from public.settings s;

-- Acesso pela API (Data API) só para usuários logados; RLS limita às próprias linhas.
grant usage on schema public to authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
revoke all on all tables in schema public from anon;
