-- Apply after 001_core.sql to restrict student access.
create table public.student_invites (
  email text primary key check (email=lower(trim(email))),
  cohort text not null default 'general',
  active boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.student_invites enable row level security;
revoke all on public.student_invites from anon, authenticated;
create or replace function public.is_enrolled()
returns boolean language sql stable security definer set search_path=public,pg_temp as $$
  select auth.uid() is not null and exists (
    select 1 from public.student_invites i
    where i.email=lower(auth.jwt()->>'email') and i.active
  );
$$;
revoke all on function public.is_enrolled() from public, anon;
grant execute on function public.is_enrolled() to authenticated;
drop policy "read published questions" on public.questions;
create policy "enrolled read published questions" on public.questions
  for select to authenticated using (published and (select public.is_enrolled()));
drop policy "own attempts insert" on public.attempts;
create policy "enrolled attempts insert" on public.attempts
  for insert to authenticated with check (
    student_id=auth.uid() and status='in_progress' and submitted_at is null and (select public.is_enrolled())
  );
