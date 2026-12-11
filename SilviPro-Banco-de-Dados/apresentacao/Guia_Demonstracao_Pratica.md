# Guia de Demonstracao Pratica no SQL Editor — SilviPro

Este guia acompanha o script exclusivo `sql/08_demonstracao.sql` para garantir uma demonstracao fluida, rapida e sem imprevistos diante do professor.

---

## Checklist Pre-Apresentacao (15 minutos antes)

1. Abrir o projeto `silvipro-bd` no Supabase e verificar que o status esta **Active** (nao pausado).
2. Se houve ensaio anterior, executar `sql/09_restauracao_dados.sql` seguido de `sql/05_insercao_dados.sql` para garantir a base no estado inicial exato.
3. Carregar `sql/08_demonstracao.sql` em uma aba do **SQL Editor**.
4. Deixar abertas em abas separadas do navegador:
   - Aba 1: **Table Editor** (schema `core`, tabela `atividade_manejo`).
   - Aba 2: **Database > Schema Visualizer** (schema `p06_operacao`).
   - Aba 3: **SQL Editor** (`08_demonstracao.sql`).
5. Manter no pendrive/notebook uma copia local completa da pasta do repositorio (incluindo `diagramas/exportacoes/*.png`, `backup/silvipro_backup_portavel.sql` e `evidencias/`).

---

## Mapa Rapido dos 14 Blocos de `sql/08_demonstracao.sql`

| Bloco | Natureza | Regra / Conceito Comprovado | Tempo |
| :---: | :--- | :--- | :---: |
| **01** | Consulta estrutural | 5 schemas modulares e 42 tabelas em 3FN | 30s |
| **02** | Consulta P06 (JOIN) | Identidade unica com retrabalho e conferencia (`RN-P06-02`, `DN-P06-07`) | 45s |
| **03** | Consulta P12 (View) | Declarado (500) vs conferido (480) vs usado (300) vs divergente (`RN-P12-01`) | 45s |
| **04** | Consulta P14 (JOIN) | Autora externa (Dra. Livia) vs registrador (Marcelo) e retificacao (`RN-P14-03`) | 45s |
| **05** | Consulta P16 (View) | Triagem, duplicidade apontando referencia e protecao urgente (`RN-P16-05`, `RN-P16-06`) | 45s |
| **06** | Seguranca / RLS | `SET LOCAL ROLE silvipro_produtor` (Rafael ve apenas UP-01; UP-02 ocultada por RLS) | 1 min |
| **07** | Transacao DML | Operador Joao atualiza `ATIV-05` e aplica 120 mudas dentro do saldo; `ROLLBACK` limpa | 1 min |
| **08** | Erro esperado (`GRANT`) | Joao (`silvipro_operador`) bloqueado ao tentar aprovar propria execucao (`E03-P07`) | 45s |
| **09** | Erro esperado (`GRANT`) | Helena (`silvipro_gestor`) bloqueada ao tentar validar orientacao tecnica (`E02-P17`) | 45s |
| **10** | Erro esperado (Trigger P14->P06) | Restricao veterinaria vigente no Lote B01 bloqueia liberacao de `ATIV-04` (`DN-P14-05`) | 1 min |
| **11** | Erro esperado (Trigger P12) | Item de mudas `divergente` bloqueado para uso em campo (`RN-P12-02`) | 45s |
| **12** | Erro esperado (Trigger P06) | Tentativa de reabrir atividade ja `concluida` bloqueada (`RN-P06-05`) | 45s |
| **13** | Seguranca / RLS (`E02-P28`) | Participacao suspensa (Tiago) ve `0` linhas, mas autoria historica permanece preservada | 1 min |
| **14** | Verificacao final | Volumetria intacta apos toda a demonstracao | 30s |

---

## Cuidados Importantes na Execucao ao Vivo

- **Selecione apenas UM bloco por vez** antes de clicar em **Run** no SQL Editor do Supabase. Os Blocos **08 a 12** geram erros propositalmente para comprovar o bloqueio pelo SGBD; se forem executados juntos com outros blocos em um unico comando, o erro esperado interrompera a execucao dos blocos seguintes.
- **Sempre finalize blocos com erro:** no SQL Editor do Supabase, cada execucao isolada de um bloco `BEGIN; ... ROLLBACK;` que dispara erro aborta automaticamente a transacao e restaura o papel para `postgres`. Caso execute manualmente sem `BEGIN`, utilize `RESET ROLE;` antes do proximo teste.
- **Perguntas frequentes da banca (respostas rapidas):**
  - *"Por que voces nao usaram o Supabase Auth?"* -> Porque o foco da disciplina e a camada de SGBD (PostgreSQL) sem frontend; usar `ROLE` nativo + `NOBYPASSRLS` + `SET LOCAL ROLE` comprova a seguranca diretamente no motor relacional sem misturar papeis de negocio com `anon`/`authenticated`/`service_role`, mantendo compatibilidade direta para conectar `auth.uid()` futuramente.
  - *"Por que Marina e Dra. Livia nao tem `CREATE ROLE`?"* -> Conforme `DD-G03`, `E02-P08`, `E06-P07` e `E08-P13`, fornecedor e veterinaria externa atuam fora da aplicacao na primeira versao; sua autoria e preservada em `core.pessoa`, separada do participante autorizado que realiza o registro.
  - *"Por que o banco usa 5 schemas em vez de 4 bancos separados?"* -> Porque P06, P12, P14 e P16 compartilham entidades centrais (`atividade_manejo`, `lote_animal`, `ocorrencia_campo`, `participacao_organizacional`, `unidade_produtiva`). Bancos separados quebrariam chaves estrangeiras e duplicariam dados; schemas modulares no mesmo banco Supabase preservam integridade referencial 3FN e permitem `GRANT USAGE` por modulo.
