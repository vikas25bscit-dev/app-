-- Members can review only the survey content attached to their own submitted
-- responses. Existing response and answer policies continue to scope the data.
create policy "Members read surveys with own submitted response"
  on public.surveys for select to authenticated
  using (exists (
    select 1
    from public.survey_responses as response
    where response.survey_id = surveys.id
      and response.user_id = (select auth.uid())
      and response.submitted_at is not null
  ));

create policy "Members read questions with own submitted response"
  on public.survey_questions for select to authenticated
  using (exists (
    select 1
    from public.survey_responses as response
    where response.survey_id = survey_questions.survey_id
      and response.user_id = (select auth.uid())
      and response.submitted_at is not null
  ));

create policy "Members read options with own submitted response"
  on public.survey_options for select to authenticated
  using (exists (
    select 1
    from public.survey_questions as question
    join public.survey_responses as response
      on response.survey_id = question.survey_id
    where question.id = survey_options.question_id
      and response.user_id = (select auth.uid())
      and response.submitted_at is not null
  ));
