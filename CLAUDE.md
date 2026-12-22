# ACE · Aprender. Conquistar. Evoluir.

Plataforma de estudos do 6º ano, com dois perfis: **aluno** (estuda) e **tutor** (acompanha em tempo real).
Uso principal: iPhone, como atalho na Tela de Início. Interface, comentários e commits em português do Brasil.

## Regras que não podem ser quebradas

1. **Nunca apagar nem sobrescrever o histórico de estudos e erros.** Ele será usado para achar as dificuldades da aluna no ano seguinte.
   - A tabela `historico` só recebe linhas novas. Não criar política de UPDATE ou DELETE.
   - Não limpar `progresso`, `resp`, `activity`, `erros`, `meta` nem `histQ`, nem como "limpeza" ou "reset".
   - O banco recusa apagar conta ou perfil que tenha estudo guardado (`on delete restrict` em `historico` e `progresso`). Não trocar por `cascade`.
2. **Questão nova entra sempre no FIM da lista do assunto.** O caderno de erros guarda a posição (`mat/decimais#12`). Não reordenar, remover nem inserir no meio. Para corrigir uma questão, editar no mesmo lugar, sem mudar a ordem das alternativas.
3. **Não renomear ids** de matérias, assuntos, lições ou jogos, nem chaves de `localStorage`: o progresso salvo aponta para eles.
4. **Treinos do tutor não contam** como progresso da aluna. Manter as travas `ROLE==="tutor"`.
5. **Repositório público.** Não incluir sobrenome, escola, e-mail real, senha ou notas da aluna. A chave `anon` do Supabase pode ficar no código; a `service_role`, nunca.

## Estrutura

Site estático, sem build, sem npm e sem framework. Publicado na Vercel.

| Arquivo | Conteúdo |
|---|---|
| `index.html` | O app inteiro: CSS, dados, telas, jogos, login e sincronização |
| `supabase.sql` | Estrutura base: `profiles`, `progresso` e regras de acesso |
| `historico.sql` | Tabela `historico` (só acréscimo) e trava contra exclusão |
| `cadastro.sql` | Gatilho que cria o perfil no cadastro, sempre como `aluno` |
| `manifest.webmanifest`, `icons/` | Atalho na Tela de Início |

`index.html` tem cerca de 690 KB: **buscar pelo nome e ler só o trecho**, nunca o arquivo inteiro. Manter tudo nele, sem dividir nem trocar de tecnologia, a menos que isso seja pedido.

### Onde fica cada coisa em `index.html`

| Procure por | O que é |
|---|---|
| `const SUBJ`, `EXAM_DAYS`, `DAYS` | Matérias, provas e cronograma |
| `const LESSONS` | Conteúdo das lições |
| `const TOPICS`, `TOPICS_OLD`, `LESSON_NOW`, `LESSON_BASE` | O que cai na prova atual, o que é revisão, o que é reforço |
| `const Q` | Banco de questões |
| `const S`, `setItem`, `logAct` | Estado e gravação |
| `function render`, `function go`, `vInicio`, `vAgenda`… | Navegação e telas (cada tela é uma função `v…`) |
| `partsOf`, `answerDuo`, `duoFinish` | Treino de Matemática em partes |
| `const GAMES`, `GAMEDEF` | Laboratório (jogos) |
| `snapshot`, `mergeState`, `syncNow`, `histFlush` | Sincronização com o Supabase |
| `checkUpdate` | Atualização automática do app |

## Formatos

**Questão:** `["pergunta", ["certa","errada","errada","errada","errada"], 0, "explicação", nível]`
- Sempre 5 alternativas diferentes, com a certa em primeiro (o app embaralha). O terceiro campo é sempre `0`.
- Nível: 1 fácil, 2 média, 3 difícil.
- Conferir a conta de cada questão e se só uma alternativa está certa. A explicação precisa ensinar, não só repetir a resposta.
- A alternativa certa não pode se entregar por ser a mais longa ou detalhada.

**Lição:** `{id, cap, t, q:"materia/assunto", steps:[["título", \`html\`], …]}`

**Dia do cronograma:** `[data, horas, blocos, …]`; bloco: `[matéria, título, objetivo, passos]`; passo: `[texto, link, minutos]`.
Os links (`T:8`, `L:mat/decimais@0-2`, `Q:mat/simulado`, `G:reta`) estão explicados no comentário acima de `DAYS`.

**Partes de Matemática:** `partsOf` divide cada assunto em partes de até 50 questões. Acrescentar questões redistribui as partes, inclusive as concluídas, e pode criar uma parte pendente em capítulo já terminado. Avisar antes de mexer em assunto com partes concluídas.

## Dados e sincronização

- Primeiro grava no aparelho (`localStorage`, prefixo `NS` por usuário), depois sobe para o Supabase. Precisa continuar funcionando sem internet.
- Tabelas: `profiles` (`id`, `nome`, `papel`, `tutor_id`), `progresso` (um JSON por aluno) e `historico` (uma linha por resposta ou atividade).
- Toda alteração passa por `setItem`, que registra a hora em `S.meta`. `mergeState` usa essa hora para decidir o que é mais novo. Não gravar direto em `S`.
- Campo novo em `S` precisa entrar em: `S`, `KEYS`, `loadState`, `snapshot`, `mergeState` e no objeto padrão de `syncNow`.
- Banco novo: rodar `supabase.sql`, `cadastro.sql` e `historico.sql`, nesta ordem.
- Mudança no banco vai em arquivo `.sql` novo, que possa rodar mais de uma vez sem erro, com instrução de uso no topo. O dono roda no SQL Editor. Nunca usar `drop table`, `truncate` ou `delete`.

## Nova prova ou novo ciclo

1. Atualizar `EXAM_DAYS`, `EXAM_HOUR_END` e `DAYS`.
2. Ajustar `TOPICS`, `TOPICS_OLD`, `LESSON_NOW`, `LESSON_BASE`, `OLD_LABEL` e `SIMULADO`.
3. Mudar `CICLO` para a data de início. O que foi feito antes continua guardado.
4. Trocar o prefixo `RF` por um **novo**, para separar erros e partes do ciclo anterior. Não reaproveitar prefixo antigo.
5. Procurar textos fixos da prova anterior, como "recuperação".

## Visual

- Usar as variáveis de `:root` (`--pen`, `--ink`, `--surface`, cor de cada matéria). Nada de cor solta.
- Toda mudança de cor vale para os **três** blocos: claro, escuro automático e `[data-theme="dark"]`.
- Fontes: Bricolage Grotesque nos títulos, Lexend no texto. Ícones em SVG, no objeto `ICON`.
- Pensar primeiro na tela de cerca de 390 px, com toque: botões grandes, sem rolagem lateral, sem depender de passar o mouse.
- Linguagem para 11 a 12 anos: frases curtas, tom de incentivo, sem ironia sobre erro.
- Texto digitado por usuário (nome, e-mail) passa por `esc()` antes de entrar no HTML.

## Antes de entregar

1. Rodar a conferência na raiz do projeto. Ela valida a sintaxe e todas as questões:

```bash
node - <<'EOF'
const fs = require("fs"), vm = require("vm");
const js = fs.readFileSync("index.html", "utf8").match(/<script>([\s\S]*?)<\/script>/)[1];
new vm.Script(js);
const Q = vm.runInNewContext(js.slice(0, js.indexOf("const $ =")) + "\n;Q");
let n = 0; const ruins = [];
for (const k in Q) Q[k].forEach((q, i) => {
  n++;
  if (q[1].length !== 5 || new Set(q[1]).size !== 5 || q[2] !== 0 || !q[3] || ![1, 2, 3].includes(q[4])) ruins.push(k + "#" + i);
});
console.log(n + " questões, " + ruins.length + " com problema", ruins);
process.exit(ruins.length ? 1 : 0);
EOF
```

2. Abrir em tela de celular, no claro e no escuro, e testar a tela alterada.
3. Se mexeu em login, gravação ou sincronização: testar como aluno e como tutor, com e sem internet, **sem usar a conta real da aluna**.
4. Conferir no diff que nenhuma questão mudou de posição.

## Como trabalhar aqui

- Uma mudança por vez, em branch própria e com pull request. Não enviar direto para a `main`.
- Mudança grande ou que toque em dados: apresentar o plano e esperar o ok.
- Não refatorar nem "melhorar" o que não foi pedido.
- Ao terminar, dizer em linguagem simples o que mudou, como testar e se há SQL para rodar.
