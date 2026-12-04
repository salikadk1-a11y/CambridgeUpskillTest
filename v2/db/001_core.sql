-- Run in a new Supabase project. Keep answer keys server-side; never expose them
-- via the browser's public client key.
create extension if not exists pgcrypto;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text not null default '',
  role text not null default 'student' check (role in ('student','teacher','admin')),
  created_at timestamptz not null default now()
);

create table public.questions (
  id text primary key,
  part_id text not null check (part_id ~ '^[RLSW][1-5]$'),
  section text not null check (section in ('Reading','Listening','Speaking','Writing')),
  set_no integer not null check (set_no > 0),
  item_no integer not null check (item_no > 0),
  task_type text not null,
  context jsonb not null,
  content jsonb not null,
  published boolean not null default false,
  unique(part_id,set_no,item_no)
);

create table private_question_keys (
  question_id text primary key references public.questions(id) on delete cascade,
  answer jsonb,
  model text,
  keywords jsonb
);
revoke all on private_question_keys from anon, authenticated;

create table public.attempts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references auth.users(id) on delete cascade,
  mode text not null check (mode in ('practice','exam_practice','mock')),
  started_at timestamptz not null default now(),
  submitted_at timestamptz,
  status text not null default 'in_progress' check (status in ('in_progress','submitted','scored'))
);

create table public.responses (
  attempt_id uuid not null references public.attempts(id) on delete cascade,
  question_id text not null references public.questions(id),
  response jsonb not null,
  submitted_at timestamptz not null default now(),
  primary key(attempt_id,question_id)
);

create table public.feedback (
  attempt_id uuid not null,
  question_id text not null,
  scorer_version text not null,
  score numeric,
  confidence text not null check (confidence in ('high','medium','low','unscorable')),
  criteria jsonb not null default '{}',
  notes jsonb not null default '[]',
  provisional boolean not null default true,
  created_at timestamptz not null default now(),
  primary key(attempt_id,question_id,scorer_version),
  foreign key(attempt_id,question_id) references public.responses(attempt_id,question_id) on delete cascade
);

create index on public.attempts(student_id,started_at desc);
create index on public.questions(part_id,set_no) where published;
alter table public.profiles enable row level security;
alter table public.questions enable row level security;
alter table public.attempts enable row level security;
alter table public.responses enable row level security;
alter table public.feedback enable row level security;
alter table private_question_keys enable row level security;

create policy "own profile" on public.profiles for select to authenticated using (id=auth.uid());
create policy "read published questions" on public.questions for select to authenticated using (published);
create policy "own attempts read" on public.attempts for select to authenticated using (student_id=auth.uid());
create policy "own attempts insert" on public.attempts for insert to authenticated with check (student_id=auth.uid() and status='in_progress' and submitted_at is null);
create policy "own responses read" on public.responses for select to authenticated using (exists(select 1 from public.attempts a where a.id=attempt_id and a.student_id=auth.uid()));
create policy "own responses insert" on public.responses for insert to authenticated with check (exists(select 1 from public.attempts a where a.id=attempt_id and a.student_id=auth.uid() and a.status='in_progress') and exists(select 1 from public.questions q where q.id=question_id and q.published));
create policy "own feedback read" on public.feedback for select to authenticated using (exists(select 1 from public.attempts a where a.id=attempt_id and a.student_id=auth.uid()));

create or replace function public.submit_response(p_attempt uuid, p_question text, p_response jsonb)
returns jsonb language plpgsql security definer set search_path = public, pg_temp as $$
declare
  v_part text;
  v_key jsonb;
  v_correct boolean;
  v_score numeric;
begin
  if auth.uid() is null then raise exception 'Sign in required'; end if;
  if not exists (select 1 from attempts where id=p_attempt and student_id=auth.uid() and status='in_progress') then
    raise exception 'Attempt unavailable';
  end if;
  select part_id into v_part from questions where id=p_question and published;
  if v_part is null then raise exception 'Question unavailable'; end if;
  insert into responses(attempt_id,question_id,response) values(p_attempt,p_question,p_response)
  on conflict(attempt_id,question_id) do update set response=excluded.response,submitted_at=now();

  if left(v_part,1) in ('R','L') then
    select answer into v_key from private_question_keys where question_id=p_question;
    if v_key is null then raise exception 'Answer key unavailable'; end if;
    v_correct := case when jsonb_typeof(v_key)='array' then v_key=p_response
      else lower(trim(both from v_key #>> '{}'))=lower(trim(both from p_response #>> '{}')) end;
    v_score := case when v_correct then 100 else 0 end;
    insert into feedback(attempt_id,question_id,scorer_version,score,confidence,criteria,provisional)
      values(p_attempt,p_question,'objective-v1',v_score,'high',jsonb_build_object('correct',v_correct),false)
    on conflict(attempt_id,question_id,scorer_version) do update
      set score=excluded.score,criteria=excluded.criteria,created_at=now();
    return jsonb_build_object('status','scored','score',v_score);
  end if;
  return jsonb_build_object('status','saved','message','Teacher or AI feedback is not yet enabled');
end $$;
revoke all on function public.submit_response(uuid,text,jsonb) from public;
revoke all on function public.submit_response(uuid,text,jsonb) from anon;
grant execute on function public.submit_response(uuid,text,jsonb) to authenticated;

-- No student update/delete policies. Finalization, answer lookup, objective marking,
-- AI scoring, teacher access and invitations belong in audited server functions.
-- Treat roles in profiles as display data: privileged functions must check an
-- admin-managed claim or a server-only role grant, not this row alone.
