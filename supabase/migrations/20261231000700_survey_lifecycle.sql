-- Restrict lifecycle and metadata changes to the survey's creating admin.
revoke delete on public.surveys from authenticated;
revoke update (title, description, category, deadline, status)
  on public.surveys from authenticated;

create or replace function public.update_survey_details(
  p_survey_id uuid,
  p_title text,
  p_description text,
  p_category text,
  p_deadline timestamptz
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  updated_survey_id uuid;
begin
  if current_user_id is null or not exists (
    select 1 from private.user_roles as roles
    where roles.user_id = current_user_id and roles.account_role = 'admin'
  ) then
    raise exception 'Administrator access required';
  end if;
  if char_length(btrim(coalesce(p_title, ''))) not between 3 and 160 then
    raise exception 'Survey title must contain 3 to 160 characters';
  end if;
  if char_length(coalesce(p_description, '')) > 5000 then
    raise exception 'Survey description must be 5000 characters or fewer';
  end if;
  if p_category not in ('Community', 'Safety', 'Parks', 'Transport', 'Other') then
    raise exception 'Unsupported survey category';
  end if;
  if p_deadline is not null and p_deadline <= now() then
    raise exception 'Survey deadline must be in the future';
  end if;

  update public.surveys as survey
  set title = btrim(p_title),
      description = btrim(coalesce(p_description, '')),
      category = p_category,
      deadline = p_deadline
  where survey.id = p_survey_id
    and survey.created_by = current_user_id
    and survey.status = 'draft'
    and not exists (
      select 1 from public.survey_responses as response
      where response.survey_id = survey.id
    )
  returning survey.id into updated_survey_id;

  if updated_survey_id is null then
    raise exception 'Draft survey not found or not editable';
  end if;
  return updated_survey_id;
end;
$$;

create or replace function public.publish_survey(p_survey_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  question_total integer;
  invalid_choice_total integer;
begin
  if current_user_id is null or not exists (
    select 1 from private.user_roles as roles
    where roles.user_id = current_user_id and roles.account_role = 'admin'
  ) then
    raise exception 'Administrator access required';
  end if;

  perform 1 from public.surveys as survey
  where survey.id = p_survey_id
    and survey.created_by = current_user_id
    and survey.status = 'draft'
    and (survey.deadline is null or survey.deadline > now())
  for update;
  if not found then
    raise exception 'Draft survey not found or its deadline has passed';
  end if;

  select count(*)::integer into question_total
  from public.survey_questions as question
  where question.survey_id = p_survey_id;
  if question_total = 0 then
    raise exception 'Add at least one question before publishing';
  end if;

  select count(*)::integer into invalid_choice_total
  from public.survey_questions as question
  where question.survey_id = p_survey_id
    and question.question_type in ('single_choice', 'multiple_choice')
    and (select count(*) from public.survey_options as option
         where option.question_id = question.id) < 2;
  if invalid_choice_total > 0 then
    raise exception 'Each choice question needs at least two options';
  end if;

  update public.surveys set status = 'published' where id = p_survey_id;
  return p_survey_id;
end;
$$;

create or replace function public.close_survey(p_survey_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  closed_survey_id uuid;
begin
  if current_user_id is null or not exists (
    select 1 from private.user_roles as roles
    where roles.user_id = current_user_id and roles.account_role = 'admin'
  ) then
    raise exception 'Administrator access required';
  end if;

  update public.surveys as survey
  set status = 'archived'
  where survey.id = p_survey_id
    and survey.created_by = current_user_id
    and survey.status = 'published'
  returning survey.id into closed_survey_id;
  if closed_survey_id is null then
    raise exception 'Published survey not found or not editable';
  end if;
  return closed_survey_id;
end;
$$;

create or replace function public.delete_survey(p_survey_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  deleted_survey_id uuid;
begin
  if current_user_id is null or not exists (
    select 1 from private.user_roles as roles
    where roles.user_id = current_user_id and roles.account_role = 'admin'
  ) then
    raise exception 'Administrator access required';
  end if;

  delete from public.surveys as survey
  where survey.id = p_survey_id
    and survey.created_by = current_user_id
    and not exists (
      select 1 from public.survey_responses as response
      where response.survey_id = survey.id
    )
  returning survey.id into deleted_survey_id;
  if deleted_survey_id is null then
    raise exception 'Survey cannot be deleted because it is missing or has responses';
  end if;
  return deleted_survey_id;
end;
$$;

revoke all on function public.update_survey_details(uuid, text, text, text, timestamptz)
  from public, anon;
revoke all on function public.publish_survey(uuid) from public, anon;
revoke all on function public.close_survey(uuid) from public, anon;
revoke all on function public.delete_survey(uuid) from public, anon;
grant execute on function public.update_survey_details(uuid, text, text, text, timestamptz)
  to authenticated;
grant execute on function public.publish_survey(uuid) to authenticated;
grant execute on function public.close_survey(uuid) to authenticated;
grant execute on function public.delete_survey(uuid) to authenticated;
