-- Question mutations use transactional, role-checked functions. Remove direct
-- table writes so admins cannot accidentally bypass draft-state validation.
revoke insert, delete on public.survey_questions from authenticated;
revoke insert (survey_id, position, prompt, question_type, is_required),
  update (position, prompt, question_type, is_required)
  on public.survey_questions from authenticated;
revoke insert, delete on public.survey_options from authenticated;
revoke insert (question_id, position, label), update (position, label)
  on public.survey_options from authenticated;

-- A survey with any response cannot be put back into draft and have its
-- questions changed underneath historical submissions.
drop policy if exists "Admins manage surveys" on public.surveys;
create policy "Admins manage surveys"
  on public.surveys for all to authenticated
  using ((select public.is_surveyra_admin()))
  with check (
    (select public.is_surveyra_admin())
    and created_by = (select auth.uid())
    and (deadline is null or deadline > now())
    and (
      status <> 'draft'
      or not exists (
        select 1 from public.survey_responses as response
        where response.survey_id = surveys.id
      )
    )
  );

create or replace function public.update_survey_question(
  p_question_id uuid,
  p_prompt text,
  p_question_type text,
  p_is_required boolean,
  p_options text[]
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  target_survey_id uuid;
  option_count integer := coalesce(array_length(p_options, 1), 0);
  option_index integer;
begin
  if current_user_id is null or not exists (
    select 1 from private.user_roles as roles
    where roles.user_id = current_user_id and roles.account_role = 'admin'
  ) then
    raise exception 'Administrator access required';
  end if;
  if p_prompt is null or char_length(btrim(p_prompt)) not between 1 and 2000 then
    raise exception 'Enter a question between 1 and 2000 characters';
  end if;
  if p_question_type is null or p_question_type not in (
    'short_text', 'single_choice', 'multiple_choice'
  ) then
    raise exception 'Unsupported question type';
  end if;
  if p_question_type in ('single_choice', 'multiple_choice') and option_count < 2 then
    raise exception 'Choice questions need at least two options';
  end if;
  if p_question_type = 'short_text' and option_count <> 0 then
    raise exception 'Text questions cannot include options';
  end if;
  if exists (
    select 1 from unnest(coalesce(p_options, array[]::text[])) as raw_option(label)
    where char_length(btrim(raw_option.label)) not between 1 and 500
  ) or (
    select count(distinct lower(btrim(raw_option.label)))
    from unnest(coalesce(p_options, array[]::text[])) as raw_option(label)
  ) <> option_count then
    raise exception 'Answer options must be non-empty and unique';
  end if;

  select survey.id into target_survey_id
  from public.surveys as survey
  where survey.created_by = current_user_id
    and survey.status = 'draft'
    and not exists (
      select 1 from public.survey_responses as response
      where response.survey_id = survey.id
    )
    and exists (
      select 1 from public.survey_questions as question
      where question.id = p_question_id and question.survey_id = survey.id
    )
  for update;
  if target_survey_id is null then
    raise exception 'Draft question not found or not editable';
  end if;

  update public.survey_questions
  set prompt = btrim(p_prompt),
      question_type = p_question_type,
      is_required = p_is_required
  where id = p_question_id;

  delete from public.survey_options where question_id = p_question_id;
  if option_count > 0 then
    for option_index in 1..option_count loop
      insert into public.survey_options (question_id, position, label)
      values (p_question_id, option_index, btrim(p_options[option_index]));
    end loop;
  end if;
  return p_question_id;
end;
$$;

create or replace function public.delete_survey_question(p_question_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  target_survey_id uuid;
begin
  if current_user_id is null or not exists (
    select 1 from private.user_roles as roles
    where roles.user_id = current_user_id and roles.account_role = 'admin'
  ) then
    raise exception 'Administrator access required';
  end if;

  select survey.id into target_survey_id
  from public.surveys as survey
  where survey.created_by = current_user_id
    and survey.status = 'draft'
    and not exists (
      select 1 from public.survey_responses as response
      where response.survey_id = survey.id
    )
    and exists (
      select 1 from public.survey_questions as question
      where question.id = p_question_id and question.survey_id = survey.id
    )
  for update;
  if target_survey_id is null then
    raise exception 'Draft question not found or not editable';
  end if;

  delete from public.survey_questions where id = p_question_id;
  perform public.reorder_survey_questions(
    target_survey_id,
    array(
      select question.id
      from public.survey_questions as question
      where question.survey_id = target_survey_id
      order by question.position
    )
  );
end;
$$;

create or replace function public.reorder_survey_questions(
  p_survey_id uuid,
  p_question_ids uuid[]
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  current_user_id uuid := (select auth.uid());
  question_count integer := coalesce(array_length(p_question_ids, 1), 0);
  current_count integer;
  position_offset integer;
  item_index integer;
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
    and not exists (
      select 1 from public.survey_responses as response
      where response.survey_id = survey.id
    )
  for update;
  if not found then
    raise exception 'Draft survey not found or not editable';
  end if;

  select count(*)::integer, coalesce(max(question.position), 0) + count(*)::integer + 1
  into current_count, position_offset
  from public.survey_questions as question
  where question.survey_id = p_survey_id;

  if question_count <> current_count
     or (select count(distinct question_id) from unnest(p_question_ids) as ids(question_id)) <> current_count
     or exists (
       select 1 from unnest(p_question_ids) as ids(question_id)
       where not exists (
         select 1 from public.survey_questions as question
         where question.id = ids.question_id and question.survey_id = p_survey_id
       )
     ) then
    raise exception 'Reorder must include every draft question exactly once';
  end if;

  update public.survey_questions
  set position = position + position_offset
  where survey_id = p_survey_id;
  for item_index in 1..question_count loop
    update public.survey_questions
    set position = item_index
    where id = p_question_ids[item_index] and survey_id = p_survey_id;
  end loop;
end;
$$;

revoke all on function public.update_survey_question(uuid, text, text, boolean, text[])
  from public, anon;
revoke all on function public.delete_survey_question(uuid) from public, anon;
revoke all on function public.reorder_survey_questions(uuid, uuid[]) from public, anon;
grant execute on function public.update_survey_question(uuid, text, text, boolean, text[])
  to authenticated;
grant execute on function public.delete_survey_question(uuid) to authenticated;
grant execute on function public.reorder_survey_questions(uuid, uuid[]) to authenticated;
