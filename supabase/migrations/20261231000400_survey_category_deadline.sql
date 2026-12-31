alter table public.surveys
  add column category text not null default 'Community'
    check (category in ('Community', 'Safety', 'Parks', 'Transport', 'Other')),
  add column deadline timestamptz;

-- Admins may only create or move a survey deadline into the future. Existing
-- published surveys can still be archived after their deadline has passed.
drop policy if exists "Admins manage surveys" on public.surveys;
create policy "Admins manage surveys"
  on public.surveys for all to authenticated
  using ((select public.is_surveyra_admin()))
  with check (
    (select public.is_surveyra_admin())
    and created_by = (select auth.uid())
    and (deadline is null or deadline > now())
  );

grant insert (created_by, title, description, category, deadline),
  update (title, description, category, deadline, status)
  on public.surveys to authenticated;
