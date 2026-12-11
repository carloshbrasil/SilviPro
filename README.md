# Projeto Academico de Banco de Dados — SilviPro (P06, P12, P14 e P16)

Projeto completo de modelagem, implementacao, seguranca, validacao e documentacao academica (normas ABNT) do banco de dados do sistema **SilviPro**, focado nos quatro modelos de negocio **P06**, **P12**, **P14** e **P16**, utilizando **PostgreSQL** hospedado e administrado na plataforma **Supabase**.

---

## 1. Objetivo do Projeto

Projetar, implementar e validar um banco de dados relacional normalizado em Terceira Forma Normal (3FN), seguro e pronto para demonstracao pratica ao vivo, fundamentado integralmente na documentacao original de Analise de Software Orientada a Objetos (ASOO) do projeto **SilviPro** (Instituto de Apoio a Producao Silvipastoril — IAPS):

- **P06** — Executar e conferir operacao de campo;
- **P12** — Receber e conferir mudas florestais;
- **P14** — Solicitar e incorporar parecer veterinario ao acompanhamento;
- **P16** — Analisar e encaminhar solicitacoes de atendimento tecnico.

---

## 2. Tecnologias Utilizadas

- **PostgreSQL (SGBD):** motor relacional responsavel por tabelas, integridade referencial, transacoes ACID, funcoes/triggers PL/pgSQL, views (`security_invoker`), controle de papeis (`ROLE`/`GRANT`/`REVOKE`) e **Row Level Security (RLS)**.
- **Supabase (Plataforma de Hospedagem e Administracao):** infraestrutura gerenciada em nuvem (plano gratuito) com **SQL Editor**, **Table Editor**, **Schema Visualizer** e painel de **Policies/Roles**.
- **SQL:** linguagem declarativa DDL, DML, DQL, DCL e TCL compativel com o SQL Editor do Supabase.
- **Draw.io (Diagrams.net):** diagramas conceituais/logicos em notacao Crow's Foot (`.drawio`, `.svg` e `.png`).
- **Microsoft Word / Google Docs (`.docx`):** documento academico estruturado conforme normas ABNT.
- **GitHub:** organizacao e versionamento dos artefatos (sem armazenamento de senhas ou chaves privadas).

---

## 3. Organizacao dos Arquivos do Projeto

```text
SilviPro-Banco-de-Dados/
├── README.md
├── .gitignore
├── Referências/                            # Fontes primarias originais (inalteradas)
├── documentacao/
│   └── Trabalho_SilviPro_ABNT.docx         # Trabalho academico completo em formato ABNT
├── diagramas/
│   ├── DER_P6.drawio
│   ├── DER_P12.drawio
│   ├── DER_P14.drawio
│   ├── DER_P16.drawio
│   ├── DER_Integrado.drawio
│   ├── Atores_Permissoes.drawio
│   └── exportacoes/
│       ├── png/                            # Exportacoes rasterizadas em alta resolucao
│       └── svg/                            # Exportacoes vetoriais
├── sql/
│   ├── 00_configuracao.sql                 # Diagnostico inicial do ambiente Supabase
│   ├── 01_schemas.sql                      # 5 schemas modulares + revogacao de PUBLIC
│   ├── 02_tabelas.sql                      # 42 tabelas em 3FN, PK, FK, CHECK, UNIQUE e indices
│   ├── 03_regras_negocio.sql               # 9 triggers de regras de negocio + 5 views seguras
│   ├── 04_usuarios_permissoes.sql          # 6 roles NOBYPASSRLS, GRANT/REVOKE e 35 politicas RLS
│   ├── 05_insercao_dados.sql               # Carga ficticia coerente dos 4 modelos
│   ├── 06_consultas_manipulacao.sql        # SELECT, JOIN, GROUP BY, subconsultas, DML e TCL
│   ├── 07_testes_validacao.sql             # 24 testes automatizados (9 positivos + 15 negativos)
│   ├── 08_demonstracao.sql                 # Script exclusivo em 14 blocos para apresentacao ao vivo
│   └── 09_restauracao_dados.sql            # Limpeza segura dos dados para repetir demonstracoes
├── supabase/
│   ├── Guia_Configuracao.md                # Tutorial completo passo a passo (12 etapas)
│   ├── Guia_Seguranca.md                   # Arquitetura de 4 camadas, RLS e Supabase Auth
│   └── Guia_Backup.md                      # Backup, restauracao e contingencia sem internet
├── evidencias/
│   ├── testes_positivos/                   # Resumo TP-01..TP-09 + pasta para prints Supabase
│   ├── testes_negativos/                   # Resumo TN-01..TN-15 + pasta para prints Supabase
│   └── resultados/                         # Logs reais de execucao no PostgreSQL 18.6 + README
├── apresentacao/
│   ├── Roteiro_Apresentacao.md             # Roteiro completo (22 passos + contingencia)
│   └── Guia_Demonstracao_Pratica.md        # Guia bloco a bloco de 08_demonstracao.sql
└── backup/
    ├── silvipro_backup_portavel.sql        # Backup SQL portavel dos 5 schemas do SilviPro
    └── contingencia_offline/               # Copia pronta de scripts, diagramas, logs e roteiro
        ├── apresentacao/
        ├── diagramas/
        ├── evidencias/
        └── sql/
```

---

## 4. Como Configurar o Supabase

Siga o tutorial detalhado em [supabase/Guia_Configuracao.md](supabase/Guia_Configuracao.md):
1. Crie uma conta gratuita em [https://supabase.com](https://supabase.com).
2. Crie o projeto `silvipro-bd` (regiao `South America — Sao Paulo`, plano Free).
3. Acesse **SQL Editor** no painel lateral esquerdo.

---

## 5. Como Executar os Scripts na Ordem Correta

No **SQL Editor** do Supabase, execute os scripts exatamente nesta sequencia:

1. `sql/00_configuracao.sql`
2. `sql/01_schemas.sql`
3. `sql/02_tabelas.sql`
4. `sql/03_regras_negocio.sql`
5. `sql/04_usuarios_permissoes.sql`
6. `sql/05_insercao_dados.sql` *(povoamento dos dados ficticios)*

---

## 6. Como Testar Permissoes, RLS e Reproduzir os 24 Testes

O SQL Editor do Supabase executa sessoes com o papel administrativo `postgres` (que ignora RLS). Para validar efetivamente as permissoes e as politicas RLS, os scripts utilizam `SET LOCAL ROLE` combinado com `app.current_pessoa_id` e `app.current_organizacao_id`:

- Execute `sql/06_consultas_manipulacao.sql` para validar consultas analiticas, insercoes, atualizacoes e transacoes (`COMMIT`/`ROLLBACK`).
- Execute `sql/07_testes_validacao.sql` para rodar todos os **24 testes** (`TP-01` a `TP-09` e `TN-01` a `TN-15`). O resultado esperado ao final e `total_testes = 24 | aprovados = 24 | reprovados = 0`.
- Consulte [supabase/Guia_Seguranca.md](supabase/Guia_Seguranca.md) para explicacao detalhada dos 6 papeis e das 35 politicas RLS.

---

## 7. Como Executar a Demonstracao Pratica

1. Consulte [apresentacao/Roteiro_Apresentacao.md](apresentacao/Roteiro_Apresentacao.md) e [apresentacao/Guia_Demonstracao_Pratica.md](apresentacao/Guia_Demonstracao_Pratica.md).
2. Abra `sql/08_demonstracao.sql` no SQL Editor do Supabase e execute **um bloco por vez** (Blocos 01 a 14).

---

## 8. Como Restaurar o Ambiente ao Estado Inicial

Apos ensaios ou apresentacoes, execute no SQL Editor:
1. `sql/09_restauracao_dados.sql` (limpa apenas os dados dos 5 schemas do SilviPro sem tocar em tabelas ou roles internos do Supabase).
2. `sql/05_insercao_dados.sql` (recarrega os dados ficticios originais e sincroniza sequencias).

Consulte [supabase/Guia_Backup.md](supabase/Guia_Backup.md) para procedimentos de backup portavel e contingencia offline.

---

## 9. Transparencia de Validacao

Todos os scripts SQL (`00` a `09`) foram executados e validados integralmente em **PostgreSQL 18.6 local** (com compatibilidade estrita ao ambiente gerenciado do Supabase), obtendo **24/24 testes aprovados** (logs reais em `evidencias/resultados/`). A criacao da conta/projeto na nuvem Supabase e a captura de telas do painel web dependem de acao manual do estudante conforme descrito em `supabase/Guia_Configuracao.md`.
