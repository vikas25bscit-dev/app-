create or replace function public.create_survey_question(
  p_survey_id uuid,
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
  question_position integer;
  created_question_id uuid;
  option_count integer := coalesce(array_length(p_options, 1), 0);
  option_index integer;
begin
  if current_user_id is null or not exists (
    select 1
    from private.user_roles as roles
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
    select 1
    from unnest(coalesce(p_options, array[]::text[])) as raw_option(label)
    where char_length(btrim(raw_option.label)) not between 1 and 500
  ) then
    raise exception 'Each answer option must contain 1 to 500 characters';
  end if;
  if (
    select count(distinct lower(btrim(raw_option.label)))
    from unnest(coalesce(p_options, array[]::text[])) as raw_option(label)
  ) <> option_count then
    raise exception 'Answer options must be unique';
  end if;

  perform 1
  from public.surveys as survey
  where survey.id = p_survey_id
    and survey.created_by = current_user_id
    and survey.status = 'draft'
  for update;
  if not found then
    raise exception 'Draft survey not found or not editable';
  end if;

  select coalesce(max(question.position), 0) + 1
  into question_position
  from public.survey_questions as question
  where question.survey_id = p_survey_id;

  insert into public.survey_questions (
    survey_id, position, prompt, question_type, is_required
  ) values (
    p_survey_id, question_position, btrim(p_prompt), p_question_type, p_is_required
  ) returning id into created_question_id;

  if option_count > 0 then
    for option_index in 1..option_count loop
      insert into public.survey_options (question_id, position, label)
      values (
        created_question_id,
        option_index,
        btrim(p_options[option_index])
      );
    end loop;
  end if;

  return created_question_id;
end;
$$;

revoke all on function public.create_survey_question(uuid, text, text, boolean, text[])
  from public, anon;
grant execute on function public.create_survey_question(uuid, text, text, boolean, text[])
  to authenticated;
