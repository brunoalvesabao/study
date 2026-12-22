-- =========================================================
-- ACE · histórico permanente de estudos
-- Supabase: SQL Editor → New query → cole tudo → Run
-- Pode rodar mais de uma vez sem erro e sem perder dados.
--
-- 1) Cria a tabela "historico": cada resposta de questão e cada atividade
--    vira uma LINHA NOVA. O app só acrescenta linhas; não existe permissão
--    para alterar nem apagar.
-- 2) Impede que apagar a conta ou o perfil leve o histórico e o progresso
--    junto: o banco recusa a exclusão enquanto houver estudo guardado.
-- =========================================================

begin;

create table if not exists public.historico (
  id        bigint generated always as identity primary key,
  aluno_id  uuid not null references public.profiles(id) on delete restrict,
  quando    timestamptz not null,               -- hora em que ela fez
  criado_em timestamptz not null default now(), -- hora em que chegou ao banco
  tipo      text not null,                      -- 'resposta' ou 'atividade'
  dados     jsonb not null default '{}'::jsonb
);

create index if not exists historico_aluno_quando on public.historico (aluno_id, quando desc);

alter table public.historico enable row level security;

-- Quem não entrou na conta não acessa nada; quem entrou só lê e acrescenta.
revoke all on public.historico from anon, authenticated;
grant select, insert on public.historico to authenticated;

drop policy if exists "aluno grava o proprio historico" on public.historico;
create policy "aluno grava o proprio historico" on public.historico
  for insert to authenticated with check (aluno_id = auth.uid());

drop policy if exists "aluno e tutor leem o historico" on public.historico;
create policy "aluno e tutor leem o historico" on public.historico
  for select to authenticated using (
    aluno_id = auth.uid()
    or exists (select 1 from public.profiles p where p.id = historico.aluno_id and p.tutor_id = auth.uid())
  );

-- Sem políticas de UPDATE e DELETE: ninguém altera nem apaga pelo app.

-- Trava contra exclusão em cascata (vale também para bancos criados com a versão antiga).
alter table public.historico drop constraint if exists historico_aluno_id_fkey;
alter table public.historico add constraint historico_aluno_id_fkey
  foreign key (aluno_id) references public.profiles(id) on delete restrict;

alter table public.progresso drop constraint if exists progresso_aluno_id_fkey;
alter table public.progresso add constraint progresso_aluno_id_fkey
  foreign key (aluno_id) references public.profiles(id) on delete restrict;

commit;

-- Faz a API do Supabase enxergar a tabela nova na hora.
notify pgrst, 'reload schema';

-- Exemplo para o ano que vem: questões que ela mais errou
-- select dados->>'q' as questao, count(*) filter (where (dados->>'certa')::boolean = false) as erros
-- from public.historico where tipo = 'resposta'
-- group by 1 order by 2 desc limit 50;
