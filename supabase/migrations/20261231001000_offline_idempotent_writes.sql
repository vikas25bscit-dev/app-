-- Client-generated identifiers let an offline retry find the same server row
-- after a request succeeds but its response is lost. Existing RLS policies and
-- unique (survey_id, user_id) constraint remain the authority for these writes.
grant insert (id) on public.surveys to authenticated;
grant insert (id) on public.survey_responses to authenticated;
