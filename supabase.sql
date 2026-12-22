-- =========================================================
-- ACE · estrutura base do banco (perfis e progresso)
-- Registro do que já existe no Supabase, para recriar o banco do zero.
-- Num banco novo, rode nesta ordem: supabase.sql → cadastro.sql → historico.sql
-- Pode rodar mais de uma vez sem erro e sem perder dados.
-- =========================================================

begin;

-- 1) Perfis: quem é aluno, quem é tutor e a qual tutor o aluno está ligado
create table if not exists public.profiles (
  id        uuid primary key references auth.users(id) on delete cascade,
  nome      text not null,
  papel     text not null check (papel in ('aluno','tutor')),
  tutor_id  uuid references public.profiles(id) on delete set null,
  criado_em timestamptz not null default now()
);

-- 2) Progresso: um registro por aluno, com tudo o que o app sincroniza
create table if not exists public.progresso (
  aluno_id      uuid primary key references public.profiles(id) on delete restrict,
  dados         jsonb not null default '{}'::jsonb,
  atualizado_em timestamptz not null default now()
);

-- 3) Segurança: cada um vê só o que é seu; o tutor vê só os próprios alunos
alter table public.profiles  enable row level security;
alter table public.progresso enable row level security;

grant select on public.profiles to authenticated;
grant select, insert, update on public.progresso to authenticated;

drop policy if exists "ver o próprio perfil e dos alunos" on public.profiles;
create policy "ver o próprio perfil e dos alunos" on public.profiles
  for select to authenticated using (id = auth.uid() or tutor_id = auth.uid());

drop policy if exists "ler progresso" on public.progresso;
create policy "ler progresso" on public.progresso
  for select to authenticated using (
    aluno_id = auth.uid()
    or exists (select 1 from public.profiles p where p.id = progresso.aluno_id and p.tutor_id = auth.uid())
  );

drop policy if exists "criar progresso" on public.progresso;
create policy "criar progresso" on public.progresso
  for insert to authenticated with check (
    aluno_id = auth.uid()
    or exists (select 1 from public.profiles p where p.id = progresso.aluno_id and p.tutor_id = auth.uid())
  );

drop policy if exists "atualizar progresso" on public.progresso;
create policy "atualizar progresso" on public.progresso
  for update to authenticated using (
    aluno_id = auth.uid()
    or exists (select 1 from public.profiles p where p.id = progresso.aluno_id and p.tutor_id = auth.uid())
  ) with check (
    aluno_id = auth.uid()
    or exists (select 1 from public.profiles p where p.id = progresso.aluno_id and p.tutor_id = auth.uid())
  );

commit;

-- 4) Ligar o aluno ao tutor (depois de criar as duas contas).
--    Troque os e-mails, tire os "--" e rode só este trecho.
-- update public.profiles set papel = 'tutor'
-- where id = (select id from auth.users where email = 'tutor@example.com');
-- update public.profiles
-- set tutor_id = (select id from auth.users where email = 'tutor@example.com')
-- where id = (select id from auth.users where email = 'aluno@example.com');
