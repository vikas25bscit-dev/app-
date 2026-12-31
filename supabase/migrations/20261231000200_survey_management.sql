-- Surveyra survey content and response data. All member access is scoped to
-- published surveys and a member's own response; admin checks use the private
-- role table from the preceding migration.

create or replace function public.is_surveyra_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from private.user_roles as roles
    where roles.user_id = (select auth.uid())
      and roles.account_role = 'admin'
  );
$$;

revoke all on function public.is_surveyra_admin() from public, anon;
grant execute on function public.is_surveyra_admin() to authenticated;

create table public.surveys (
  id uuid primary key default gen_random_uuid(),
  created_by uuid not null references auth.users (id) on delete restrict,
  title text not null check (char_length(btrim(title)) between 3 and 160),
  description text not null default '' check (char_length(description) <= 5000),
  status text not null default 'draft'
    check (status in ('draft', 'published', 'archived')),
  published_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (status <> 'published' or published_at is not null)
);

create index surveys_published_idx on public.surveys (published_at desc)
  where status = 'published';

create table public.survey_questions (
  id uuid primary key default gen_random_uuid(),
  survey_id uuid not null references public.surveys (id) on delete cascade,
  position integer not null check (position > 0),
  prompt text not null check (char_length(btrim(prompt)) between 1 and 2000),
  question_type text not null check (question_type in (
    'short_text', 'long_text', 'single_choice', 'multiple_choice', 'number', 'yes_no'
  )),
  is_required boolean not null default false,
  created_at timestamptz not null default now(),
  unique (survey_id, position),
  unique (id, survey_id)
);

create table public.survey_options (
  id uuid primary key default gen_random_uuid(),
  question_id uuid not null references public.survey_questions (id) on delete cascade,
  position integer not null check (position > 0),
  label text not null check (char_length(btrim(label)) between 1 and 500),
  unique (question_id, position),
  unique (id, question_id)
);

create table public.survey_responses (
  id uuid primary key default gen_random_uuid(),
  survey_id uuid not null references public.surveys (id) on delete restrict,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at timestamptz not null default now(),
  submitted_at timestamptz,
  unique (survey_id, user_id),
  unique (id, survey_id)
);

create index survey_responses_user_history_idx
  on public.survey_responses (user_id, created_at desc);

create table public.survey_answers (
  id uuid primary key default gen_random_uuid(),
  response_id uuid not null references public.survey_responses (id) on delete cascade,
  question_id uuid not null references public.survey_questions (id) on delete restrict,
  answer_text text check (answer_text is null or char_length(answer_text) <= 10000),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (response_id, question_id),
  unique (id, question_id)
);

create table public.survey_answer_options (
  answer_id uuid not null,
  question_id uuid not null,
  option_id uuid not null,
  primary key (answer_id, option_id),
  foreign key (answer_id, question_id)
    references public.survey_answers (id, question_id) on delete cascade,
  foreign key (option_id, question_id)
    references public.survey_options (id, question_id) on delete cascade
);

create index survey_answers_question_idx on public.survey_answers (question_id);

-- Keep publication timestamps and edit timestamps server-controlled.
create or replace function public.set_survey_timestamps()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  if new.status = 'published' and old.status is distinct from 'published' then
    new.published_at := now();
  end if;
  return new;
end;
$$;

revoke all on function public.set_survey_timestamps() from public, anon, authenticated;
create trigger set_survey_timestamps_before_update
  before update on public.surveys
  for each row execute function public.set_survey_timestamps();

create or replace function public.set_answer_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

revoke all on function public.set_answer_updated_at() from public, anon, authenticated;
create trigger set_answer_updated_at_before_update
  before update on public.survey_answers
  for each row execute function public.set_answer_updated_at();

create or replace function public.validate_survey_answer_option()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  answer_question_type text;
begin
  select question.question_type into answer_question_type
  from public.survey_answers as answer
  join public.survey_questions as question on question.id = answer.question_id
  where answer.id = new.answer_id and answer.question_id = new.question_id
  for update of answer;

  if answer_question_type is null
     or answer_question_type not in ('single_choice', 'multiple_choice') then
    raise exception 'Options can only be selected for choice questions';
  end if;
  if answer_question_type = 'single_choice' and exists (
    select 1 from public.survey_answer_options as selected
    where selected.answer_id = new.answer_id
  ) then
    raise exception 'A single-choice answer can select only one option';
  end if;
  return new;
end;
$$;

revoke all on function public.validate_survey_answer_option() from public, anon, authenticated;
create trigger validate_survey_answer_option_before_insert
  before insert on public.survey_answer_options
  for each row execute function public.validate_survey_answer_option();

alter table public.surveys enable row level security;
alter table public.survey_questions enable row level security;
alter table public.survey_options enable row level security;
alter table public.survey_responses enable row level security;
alter table public.survey_answers enable row level security;
alter table public.survey_answer_options enable row level security;

revoke all on table public.surveys, public.survey_questions, public.survey_options,
  public.survey_responses, public.survey_answers, public.survey_answer_options
  from public, anon, authenticated;

grant select on public.surveys, public.survey_questions, public.survey_options
  to authenticated;
grant insert (created_by, title, description),
  update (title, description, status), delete on public.surveys to authenticated;
grant insert (survey_id, position, prompt, question_type, is_required),
  update (position, prompt, question_type, is_required), delete
  on public.survey_questions to authenticated;
grant insert (question_id, position, label), update (position, label), delete
  on public.survey_options to authenticated;

grant select on public.survey_responses, public.survey_answers,
  public.survey_answer_options to authenticated;
grant insert (survey_id, user_id) on public.survey_responses to authenticated;
grant update (submitted_at), delete on public.survey_responses to authenticated;
grant insert (response_id, question_id, answer_text),
  update (answer_text), delete on public.survey_answers to authenticated;
grant insert (answer_id, question_id, option_id), delete
  on public.survey_answer_options to authenticated;

create policy "Admins manage surveys"
  on public.surveys for all to authenticated
  using ((select public.is_surveyra_admin()))
  with check (
    (select public.is_surveyra_admin())
    and created_by = (select auth.uid())
  );
create policy "Members read published surveys"
  on public.surveys for select to authenticated
  using (status = 'published');

create policy "Admins manage survey questions"
  on public.survey_questions for all to authenticated
  using ((select public.is_surveyra_admin()))
  with check ((select public.is_surveyra_admin()));
create policy "Members read published survey questions"
  on public.survey_questions for select to authenticated
  using (exists (
    select 1 from public.surveys as survey
    where survey.id = survey_id and survey.status = 'published'
  ));

create policy "Admins manage survey options"
  on public.survey_options for all to authenticated
  using ((select public.is_surveyra_admin()))
  with check ((select public.is_surveyra_admin()));
create policy "Members read published survey options"
  on public.survey_options for select to authenticated
  using (exists (
    select 1
    from public.survey_questions as question
    join public.surveys as survey on survey.id = question.survey_id
    where question.id = question_id and survey.status = 'published'
  ));

create policy "Members read own responses and admins read all"
  on public.survey_responses for select to authenticated
  using (user_id = (select auth.uid()) or (select public.is_surveyra_admin()));
create policy "Members start one response to a published survey"
  on public.survey_responses for insert to authenticated
  with check (
    user_id = (select auth.uid())
    and submitted_at is null
    and exists (
      select 1 from public.surveys as survey
      where survey.id = survey_id and survey.status = 'published'
    )
  );
create policy "Members submit an unsubmitted own response"
  on public.survey_responses for update to authenticated
  using (user_id = (select auth.uid()) and submitted_at is null)
  with check (user_id = (select auth.uid()) and submitted_at is not null);
create policy "Members delete an unsubmitted own response"
  on public.survey_responses for delete to authenticated
  using (user_id = (select auth.uid()) and submitted_at is null);

create policy "Members read own answers and admins read all"
  on public.survey_answers for select to authenticated
  using (
    (select public.is_surveyra_admin())
    or exists (
      select 1 from public.survey_responses as response
      where response.id = response_id and response.user_id = (select auth.uid())
    )
  );
create policy "Members add answers to own unsubmitted responses"
  on public.survey_answers for insert to authenticated
  with check (exists (
    select 1 from public.survey_responses as response
    join public.survey_questions as question
      on question.id = question_id and question.survey_id = response.survey_id
    where response.id = response_id
      and response.user_id = (select auth.uid())
      and response.submitted_at is null
  ));
create policy "Members edit answers to own unsubmitted responses"
  on public.survey_answers for update to authenticated
  using (exists (
    select 1 from public.survey_responses as response
    where response.id = response_id
      and response.user_id = (select auth.uid())
      and response.submitted_at is null
  ))
  with check (exists (
    select 1 from public.survey_responses as response
    join public.survey_questions as question
      on question.id = question_id and question.survey_id = response.survey_id
    where response.id = response_id
      and response.user_id = (select auth.uid())
      and response.submitted_at is null
  ));
create policy "Members delete answers to own unsubmitted responses"
  on public.survey_answers for delete to authenticated
  using (exists (
    select 1 from public.survey_responses as response
    where response.id = response_id
      and response.user_id = (select auth.uid())
      and response.submitted_at is null
  ));

create policy "Members read own answer options and admins read all"
  on public.survey_answer_options for select to authenticated
  using (
    (select public.is_surveyra_admin())
    or exists (
      select 1
      from public.survey_answers as answer
      join public.survey_responses as response on response.id = answer.response_id
      where answer.id = answer_id and response.user_id = (select auth.uid())
    )
  );
create policy "Members select options for own unsubmitted answers"
  on public.survey_answer_options for insert to authenticated
  with check (exists (
    select 1
    from public.survey_answers as answer
    join public.survey_responses as response on response.id = answer.response_id
    where answer.id = answer_id
      and answer.question_id = question_id
      and response.user_id = (select auth.uid())
      and response.submitted_at is null
  ));
create policy "Members remove options from own unsubmitted answers"
  on public.survey_answer_options for delete to authenticated
  using (exists (
    select 1
    from public.survey_answers as answer
    join public.survey_responses as response on response.id = answer.response_id
    where answer.id = answer_id
      and response.user_id = (select auth.uid())
      and response.submitted_at is null
  ));

create policy "Admins read all profiles"
  on public.profiles for select to authenticated
  using ((select public.is_surveyra_admin()));
