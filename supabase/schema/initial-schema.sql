-- Initial schema for the generic game-development voting platform.
-- Applied to abstimmungsplattform-dev on 2026-12-01.
-- Passwords are never stored here; Supabase Auth manages credentials.

create extension if not exists pgcrypto;

create table if not exists public.projects (
  id uuid primary key default gen_random_uuid(),
  slug text not null unique,
  name text not null,
  repository_url text,
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.project_members (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects(id) on delete cascade,
  auth_user_id uuid references auth.users(id) on delete set null,
  email text,
  display_name text not null,
  decision_eligible boolean not null default true,
  access_enabled boolean not null default false,
  created_at timestamptz not null default now(),
  unique (project_id, email),
  unique (project_id, auth_user_id),
  unique (project_id, display_name)
);

create table if not exists public.polls (
  id uuid primary key default gen_random_uuid(),
  project_id uuid not null references public.projects(id) on delete cascade,
  questionnaire_key text not null,
  title text not null,
  status text not null default 'open' check (status in ('draft','open','closed','archived')),
  questionnaire jsonb not null,
  binding boolean not null default false,
  created_at timestamptz not null default now(),
  unique (project_id, questionnaire_key)
);

create table if not exists public.poll_responses (
  id uuid primary key default gen_random_uuid(),
  poll_id uuid not null references public.polls(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  answers jsonb not null,
  submitted_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (poll_id, user_id)
);

create index if not exists project_members_user_project_idx
  on public.project_members(auth_user_id, project_id) where access_enabled = true;
create index if not exists polls_project_status_idx on public.polls(project_id, status);
create index if not exists poll_responses_user_poll_idx on public.poll_responses(user_id, poll_id);

alter table public.projects enable row level security;
alter table public.project_members enable row level security;
alter table public.polls enable row level security;
alter table public.poll_responses enable row level security;

create policy "members can view assigned projects"
on public.projects for select to authenticated
using (exists (
  select 1 from public.project_members pm
  where pm.project_id = projects.id and pm.auth_user_id = (select auth.uid())
    and pm.access_enabled = true and pm.decision_eligible = true
));

create policy "users can view own project membership"
on public.project_members for select to authenticated
using (auth_user_id = (select auth.uid()));

create policy "members can view project polls"
on public.polls for select to authenticated
using (exists (
  select 1 from public.project_members pm
  where pm.project_id = polls.project_id and pm.auth_user_id = (select auth.uid())
    and pm.access_enabled = true and pm.decision_eligible = true
));

create policy "users can view own poll responses"
on public.poll_responses for select to authenticated
using (user_id = (select auth.uid()));

create policy "users can submit own poll responses"
on public.poll_responses for insert to authenticated
with check (
  user_id = (select auth.uid()) and exists (
    select 1 from public.polls p
    join public.project_members pm on pm.project_id = p.project_id
    where p.id = poll_responses.poll_id and p.status = 'open'
      and pm.auth_user_id = (select auth.uid())
      and pm.access_enabled = true and pm.decision_eligible = true
  )
);

create policy "users can update own poll responses"
on public.poll_responses for update to authenticated
using (user_id = (select auth.uid()))
with check (
  user_id = (select auth.uid()) and exists (
    select 1 from public.polls p
    join public.project_members pm on pm.project_id = p.project_id
    where p.id = poll_responses.poll_id and p.status = 'open'
      and pm.auth_user_id = (select auth.uid())
      and pm.access_enabled = true and pm.decision_eligible = true
  )
);

revoke all on public.projects, public.project_members, public.polls, public.poll_responses from anon, authenticated;
grant select on public.projects, public.project_members, public.polls to authenticated;
grant select, insert, update on public.poll_responses to authenticated;

insert into public.projects (slug, name, repository_url)
values ('space-control', 'Space Control', 'https://github.com/dirkes-mmd-games/space-control')
on conflict (slug) do update set name = excluded.name, repository_url = excluded.repository_url;

insert into public.project_members (project_id, email, display_name, decision_eligible, access_enabled)
select id, 'dirk.adolph@googlemail.com', 'Dirk', true, false from public.projects where slug = 'space-control'
on conflict (project_id, email) do update set display_name = excluded.display_name, decision_eligible = excluded.decision_eligible;

insert into public.project_members (project_id, email, display_name, decision_eligible, access_enabled)
select id, 'markus.ibele@web.de', 'Markus', true, false from public.projects where slug = 'space-control'
on conflict (project_id, email) do update set display_name = excluded.display_name, decision_eligible = excluded.decision_eligible;

insert into public.project_members (project_id, email, display_name, decision_eligible, access_enabled)
select id, null, 'Marc', true, false from public.projects where slug = 'space-control'
on conflict (project_id, display_name) do update set decision_eligible = excluded.decision_eligible;

insert into public.polls (project_id, questionnaire_key, title, status, questionnaire, binding)
select id, 'SC-TEST-001', 'Testfragebogen – Space Control', 'open',
  '{
    "questionnaire_id":"SC-TEST-001","title":"Testfragebogen – Space Control","status":"technical_test","binding":false,
    "questions":[
      {"id":"Q1","text":"Soll das Spiel weiterhin mit dem Spielfeld mit den Planetenringen stattfinden?","type":"yes_no","follow_up":{"type":"single_choice","visible_when":"yes","options":[{"id":"independent_rings","label":"Alle drei Ringe unabhängig voneinander drehbar"},{"id":"limited_rotation","label":"Eingeschränkte Drehbarkeit"},{"id":"event_rotation","label":"Drehungen hauptsächlich durch Ereignisse oder Aktionen ausgelöst"},{"id":"simplified_rings","label":"Ringe beibehalten, Mechanik aber vereinfachen"}]}},
      {"id":"Q2","text":"Sollen weiterhin Aliens als Zwischen- und Endgegner im Spiel vorkommen?","type":"yes_no","follow_up":{"type":"multiple_choice","visible_when":"yes","options":[{"id":"intermediate","label":"Zwischengegner"},{"id":"final","label":"Endgegner"},{"id":"event_driven","label":"Ereignisgesteuerte Gegner"},{"id":"faction","label":"Eigenständige Alien-Fraktion"}],"free_text":true}},
      {"id":"Q3","text":"Wie sollen die Raumschiffe gebaut und auf das Spielfeld gebracht werden?","type":"single_choice","options":[{"id":"resource_based","label":"Ressourcenbasierter Bau"},{"id":"shipyard","label":"Bau in Werften auf Planeten"},{"id":"modular","label":"Modularer Raumschiffbau"},{"id":"predefined","label":"Vorgegebener Raumschiffbestand"},{"id":"combined","label":"Kombination mehrerer Ansätze"}],"additional_options":{"type":"multiple_choice","options":[{"id":"resource_costs","label":"Ressourcenkosten"},{"id":"shipyard_location","label":"Werft/Planet als Bauort"},{"id":"w12_deployment","label":"W12 zur Bestimmung von Einsatz oder Position"},{"id":"modules","label":"Module/Komponenten"},{"id":"starting_ships","label":"Startschiffe"}]},"free_text":true}
    ]
  }'::jsonb, false
from public.projects where slug = 'space-control'
on conflict (project_id, questionnaire_key) do update
set title = excluded.title, questionnaire = excluded.questionnaire, binding = excluded.binding;
