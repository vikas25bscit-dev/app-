-- Return dashboard data only for the signed-in user's assigned role. The
-- private role table and survey responses remain inaccessible to direct reads.
create or replace function public.get_dashboard_summary()
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  account_role text;
  dashboard_stats jsonb;
  recent_activity jsonb;
  current_user_id uuid;
begin
  current_user_id := (select auth.uid());
  if current_user_id is null then
    raise exception 'Authentication required';
  end if;

  select roles.account_role into account_role
  from private.user_roles as roles
  where roles.user_id = current_user_id;

  if account_role is null then
    raise exception 'Account role is not assigned';
  end if;

  if account_role = 'admin' then
    select jsonb_build_object(
      'total_surveys', (select count(*) from public.surveys),
      'published_surveys', (select count(*) from public.surveys where status = 'published'),
      'total_responses', (
        select count(*) from public.survey_responses where submitted_at is not null
      )
    ) into dashboard_stats;

    select coalesce(jsonb_agg(jsonb_build_object(
      'survey_title', recent.title,
      'member_name', recent.full_name,
      'occurred_at', recent.submitted_at,
      'kind', 'response'
    ) order by recent.submitted_at desc), '[]'::jsonb)
    into recent_activity
    from (
      select survey.title, profile.full_name, response.submitted_at
      from public.survey_responses as response
      join public.surveys as survey on survey.id = response.survey_id
      join public.profiles as profile on profile.id = response.user_id
      where response.submitted_at is not null
      order by response.submitted_at desc
      limit 5
    ) as recent;
  else
    select jsonb_build_object(
      'available_surveys', (
        select count(*) from public.surveys where status = 'published'
      ),
      'submitted_responses', (
        select count(*) from public.survey_responses
        where user_id = current_user_id and submitted_at is not null
      )
    ) into dashboard_stats;

    select coalesce(jsonb_agg(jsonb_build_object(
      'survey_title', recent.title,
      'occurred_at', recent.submitted_at,
      'kind', 'response'
    ) order by recent.submitted_at desc), '[]'::jsonb)
    into recent_activity
    from (
      select survey.title, response.submitted_at
      from public.survey_responses as response
      join public.surveys as survey on survey.id = response.survey_id
      where response.user_id = current_user_id
        and response.submitted_at is not null
      order by response.submitted_at desc
      limit 5
    ) as recent;
  end if;

  return jsonb_build_object(
    'role', account_role,
    'stats', dashboard_stats,
    'recent_activity', recent_activity
  );
end;
$$;

revoke all on function public.get_dashboard_summary() from public, anon;
grant execute on function public.get_dashboard_summary() to authenticated;
