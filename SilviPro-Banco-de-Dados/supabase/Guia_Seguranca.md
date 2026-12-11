# Guia de Seguranca, Papeis e Row Level Security (RLS) — SilviPro

Este documento detalha o modelo de controle de acesso implementado diretamente no PostgreSQL hospedado pelo Supabase para os modelos P06, P12, P14 e P16 do **SilviPro**, fundamentado nas entrevistas simuladas (`E02-P08` a `E02-P10`, `E02-P15`, `E02-P17`, `E03-P09`, `E05-P05`, `E06-P07`, `E08-P13`) e no Caderno (`DD-G02`, `DD-G03`, `TR-01`, `TR-06`).

---

## 1. Arquitetura de Defesa em Profundidade (4 Camadas)

1. **Camada 1 — Isolamento de Schemas e Menor Privilegio (`REVOKE` / `GRANT`):**
   - Todos os privilegios padrao de `PUBLIC` foram revogados nos 5 schemas (`core`, `p06_operacao`, `p12_mudas`, `p14_veterinario`, `p16_solicitacoes`).
   - Cada papel recebe `USAGE` apenas nos schemas que pertencem ao seu escopo de trabalho e `SELECT`/`INSERT`/`UPDATE` somente nas tabelas e **colunas** necessarias.
   - Nenhum dos 6 papeis de negocio recebe `DELETE` em tabelas de historico operacional (`DN-G09`).
2. **Camada 2 — Controle em Nivel de Coluna:**
   - Exemplo 1: `silvipro_produtor` recebe `SELECT (pessoa_id, nome_completo, natureza)` em `core.pessoa`, ocultando telefones e e-mails pessoais dos trabalhadores (`E05-P07`).
   - Exemplo 2: `silvipro_resp_tecnica` recebe `UPDATE (status, validador_participacao_id, data_decisao, motivo_decisao)` em `core.versao_orientacao`, enquanto `silvipro_gestor` nao possui permissao de `UPDATE` nessa tabela (`E02-P17`).
3. **Camada 3 — Row Level Security (`ENABLE` + `FORCE ROW LEVEL SECURITY`):**
   - Controla **quais registros** de uma mesma tabela cada usuario pode consultar ou gravar, filtrando por:
     - `organizacao_id` da sessao (`DN-G03`, `E02-P10`);
     - `unidade_id` vinculada em `core.participacao_unidade` (`E02-P15`, `E03-P09`, `E05-P05`);
     - `status = 'ativa'` em `core.participacao_organizacional` (`E02-P28`: suspensao/desligamento bloqueia imediatamente o acesso, preservando a autoria historica!).
4. **Camada 4 — Triggers de Regras de Negocio e Autoridade:**
   - Validam maquinas de estado (`OBJ-06`), dupla confirmacao (`RN-P06-01`), bloqueio por restricao veterinaria vigente (`DN-P14-05`), bloqueio de mudas divergentes e limite de saldo (`RN-P12-02`, `DN-P12-04`), imutabilidade de manifestacoes veterinarias (`RN-P14-03`) e ausencia de ciclos em duplicidade (`DN-P16-04`).

---

## 2. Diferenca entre Permissoes em Nivel de Tabela e em Nivel de Registro (RLS)

| Aspecto | Permissao em Nivel de Tabela/Coluna (`GRANT`/`REVOKE`) | Permissao em Nivel de Registro (`RLS` / `CREATE POLICY`) |
| :--- | :--- | :--- |
| **O que controla** | Se um papel pode executar `SELECT`, `INSERT`, `UPDATE` ou `DELETE` em uma tabela ou coluna | Quais **linhas** especificas da tabela sao visiveis ou gravaveis pelo usuario atual |
| **Comportamento ao bloquear** | Retorna erro explicito `permission denied for table/schema` | Em `SELECT`, retorna **0 linhas** (ocultamento silencioso); em `INSERT`/`UPDATE`, retorna erro `new row violates row-level security policy` |
| **Exemplo no SilviPro** | `silvipro_operador` nao tem `INSERT` em `p06_operacao.conferencia_execucao` (nao aprova proprio servico) | `silvipro_produtor` (Rafael) tem `SELECT` em `p16_solicitacoes.solicitacao_atendimento`, mas o RLS exibe apenas registros da `UP-01` e oculta a `UP-02` |

---

## 3. Segregacao: Supabase Auth vs Papeis PostgreSQL vs Papeis de Negocio

Para atender a Secao 10.4 sem introduzir complexidade desnecessaria de frontend/autenticacao:

1. **Usuarios do Supabase Auth (`auth.users`):** contas de aplicacao gerenciadas pelo modulo GoTrue do Supabase (e-mail/senha, JWT). Nao foram obrigatorias nesta etapa pois nao ha frontend/API em producao.
2. **Papeis internos do Supabase (`anon`, `authenticated`, `service_role`):** papeis nativos da infraestrutura Supabase usados pela Data API (PostgREST). **Nao foram alterados nem removidos.**
3. **Papeis administrativos do projeto (`postgres`, `supabase_admin`):** usados apenas para administracao, DDL e manutencao; possuem `BYPASSRLS` e **nunca** devem ser usados sozinhos para validar restricoes de acesso.
4. **Papeis de negocio do SilviPro (implementados como `ROLE` PostgreSQL `NOLOGIN NOBYPASSRLS`):**
   - `silvipro_gestor` (Helena Duarte)
   - `silvipro_tecnico` (Marcelo Costa)
   - `silvipro_resp_tecnica` (Eng. Camila Nunes)
   - `silvipro_operador` (Joao Batista Ferreira)
   - `silvipro_produtor` (Rafael Souza / Clara Mendes)
   - `silvipro_admin_org` (Lucas Andrade)
5. **Atores de negocio externos SEM conta no SGBD (`DD-G03`):**
   - Fornecedora de mudas (Marina Lopes) e Medica-Veterinaria externa (Dra. Livia Moreira) atuam fora da aplicacao; sao representadas apenas como dados em `core.pessoa` (preservando autoria e origem), sem papel de acesso ao banco.

---

## 4. Como Validar Permissoes e RLS Corretamente no SQL Editor do Supabase

Como o SQL Editor do Supabase executa sessoes como `postgres` (que possui `BYPASSRLS`), toda validacao de seguranca deve alternar explicitamente o papel dentro de uma transacao usando `SET LOCAL ROLE` e as variaveis de contexto da sessao:

```sql
BEGIN;
    -- 1. Alternar para o papel restrito (NOBYPASSRLS)
    SET LOCAL ROLE silvipro_produtor;
    -- 2. Informar a identidade da pessoa e organizacao simuladas
    SET LOCAL app.current_pessoa_id = '5';      -- Rafael Souza (UP-01)
    SET LOCAL app.current_organizacao_id = '1'; -- IAPS

    -- 3. Confirmar o papel efetivo em execucao
    SELECT current_user;

    -- 4. Testar consulta filtrada automaticamente pelo RLS (ve apenas UP-01)
    SELECT codigo, unidade_id, status
    FROM p16_solicitacoes.solicitacao_atendimento;
ROLLBACK;
```

Ao encerrar a transacao (`ROLLBACK` ou `COMMIT`), o PostgreSQL restaura automaticamente o papel original (`postgres`), garantindo seguranca e isolamento entre blocos de teste.

> **Evolucao futura para Supabase Auth:** Caso o sistema frontend (React + Node.js) seja conectado ao Supabase Auth, basta adicionar uma coluna `auth_user_id UUID UNIQUE` em `core.pessoa` e atualizar `core.fn_pessoa_atual_id()` para ler `COALESCE(NULLIF(current_setting('app.current_pessoa_id', true), '')::BIGINT, (SELECT pessoa_id FROM core.pessoa WHERE auth_user_id = auth.uid()))`, mantendo todas as 35 politicas RLS intactas.
