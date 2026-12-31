drop policy if exists "Members start one response to a published survey"
  on public.survey_responses;
create policy "Members start one response to a published survey"
  on public.survey_responses for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and submitted_at is null
    and exists (
      select 1 from public.surveys as survey
      where survey.id = survey_id
        and survey.status = 'published'
        and (survey.deadline is null or survey.deadline > now())
    )
  );
