create or replace function public.finish_attempt(p_attempt uuid)
returns jsonb language plpgsql security definer set search_path=public,pg_temp as $$
declare v_count integer;
begin
  if auth.uid() is null then raise exception 'Sign in required'; end if;
  update public.attempts set status='submitted',submitted_at=now()
    where id=p_attempt and student_id=auth.uid() and status='in_progress';
  if not found then raise exception 'Attempt unavailable'; end if;
  select count(*) into v_count from public.responses where attempt_id=p_attempt;
  return jsonb_build_object('status','submitted','responses',v_count);
end $$;
revoke all on function public.finish_attempt(uuid) from public,anon;
grant execute on function public.finish_attempt(uuid) to authenticated;
