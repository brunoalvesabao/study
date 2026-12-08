-- =========================================================
-- ACE · histórico permanente de estudos
-- Rode UMA vez no Supabase: SQL Editor → New query → cole tudo → Run
--
-- Cria a tabela "historico": cada resposta de questão e cada atividade
-- vira uma LINHA NOVA. O app só acrescenta linhas; não existe permissão
-- para alterar nem apagar. Assim nada do que a aluna estudou se perde,
-- e no ano que vem dá para levantar as dificuldades dela.
-- =========================================================

create table if not exists public.historico (
  id        bigint generated always as identity primary key,
  aluno_id  uuid not null references public.profiles(id) on delete cascade,
  quando    timestamptz not null,               -- hora em que ela fez
  criado_em timestamptz not null default now(), -- hora em que chegou ao banco
  tipo      text not null,                      -- 'resposta' ou 'atividade'
  dados     jsonb not null default '{}'::jsonb
);

create index if not exists historico_aluno_quando on public.historico (aluno_id, quando desc);

alter table public.historico enable row level security;

drop policy if exists "aluno grava o proprio historico" on public.historico;
create policy "aluno grava o proprio historico" on public.historico
  for insert with check (aluno_id = auth.uid());

drop policy if exists "aluno e tutor leem o historico" on public.historico;
create policy "aluno e tutor leem o historico" on public.historico
  for select using (
    aluno_id = auth.uid()
    or exists (select 1 from public.profiles p where p.id = historico.aluno_id and p.tutor_id = auth.uid())
  );

-- Sem políticas de UPDATE e DELETE: ninguém altera nem apaga pelo app.

-- Exemplo para o ano que vem: questões que ela mais errou
-- select dados->>'q' as questao, count(*) filter (where (dados->>'certa')::boolean = false) as erros
-- from public.historico where tipo = 'resposta'
-- group by 1 order by 2 desc limit 50;
