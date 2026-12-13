# Roteiro de Apresentacao Pratica — Projeto Banco de Dados SilviPro

Este roteiro cobre integralmente os **22 passos obrigatorios** da Secao 16 para a apresentacao ao vivo do projeto **SilviPro** (modelos P06, P12, P14 e P16) utilizando **PostgreSQL no Supabase**, alem do roteiro alternativo de contingencia sem internet.

**Duracao sugerida:** 20 a 25 minutos (10 min de contextualizacao e modelagem + 12 min de demonstracao ao vivo no Supabase + 3 min de resultados e perguntas).

---

## Parte 1 — Contextualizacao, Modelos de Negocio e Arquitetura (Passos 1 a 5)

| Passo | Topico | O que apresentar e explicar ao professor | Apoio visual |
| :---: | :--- | :--- | :--- |
| **1** | **O que e o SilviPro** | Sistema proposto para apoiar o acompanhamento tecnico integrado de sistemas silvipastoris (arvores, pastagens e animais) pelo IAPS e instituicoes parceiras, substituindo cadernos, planilhas e conversas dispersas (`E01-P02`, `E02-P01`). | Documento ABNT / Slides |
| **2** | **Objetivos do sistema** | Objetivo geral: tornar o acompanhamento integrado, rastreavel e confiavel (`E02-P02`). Objetivos especificos: preservar historico de decisoes e autoria, separar execucao de conferencia, controlar procedencia de mudas, incorporar pareceres veterinarios sem prontuario clinico e triar demandas de atendimento. | Documento ABNT |
| **3** | **Os 4 modelos de negocio** | Explicar escopo e integracao de **P06** (executar e conferir operacao de campo), **P12** (receber e conferir mudas florestais), **P14** (solicitar e incorporar parecer veterinario) e **P16** (analisar e encaminhar solicitacoes de atendimento). Destacar o que fica fora do escopo (ERP, compras, estoque comercial, prontuario veterinario completo, modo offline — `TR-07`). | Documento ABNT |
| **4** | **Diagramas (DERs e Atores)** | Apresentar os 4 DERs individuais (`DER_P6`, `DER_P12`, `DER_P14`, `DER_P16`), o `DER_Integrado` (5 schemas / 42 tabelas em 3FN) e o diagrama complementar `Atores_Permissoes` (6 papeis no banco + 2 atores externos sem conta). | `diagramas/exportacoes/*.png` |
| **5** | **Justificativa PostgreSQL + Supabase** | Deixar claro: **PostgreSQL** e o SGBD relacional (ACID, triggers PL/pgSQL, roles nativos, RLS); **Supabase** e a plataforma gerenciada de hospedagem, administracao (Table Editor, Schema Visualizer, SQL Editor) e seguranca. Citacao direta da entrevista `E02-P14` que ja preve Supabase + PostgreSQL. | Tabela comparativa (Secao 7) |

---

## Parte 2 — Exploracao Visual no Painel do Supabase (Passos 6 a 9)

| Passo | Topico | Acao no painel do Supabase | O que destacar |
| :---: | :--- | :--- | :--- |
| **6** | **Acesso ao painel** | Abrir `https://supabase.com/dashboard` e selecionar o projeto `silvipro-bd` (plano gratuito, regiao Sao Paulo). | Infraestrutura em nuvem sem instalacao local |
| **7** | **Table Editor** | Abrir **Table Editor**, alternar o seletor de schema (`core`, `p06_operacao`, `p12_mudas`, `p14_veterinario`, `p16_solicitacoes`) e mostrar registros ficticios em `core.atividade_manejo`, `p12_mudas.item_entrega` e `p16_solicitacoes.solicitacao_atendimento`. | Dados realistas e coerentes com os personagens das entrevistas |
| **8** | **Schema Visualizer** | Abrir **Database > Schema Visualizer** e exibir os relacionamentos PK/FK gerados automaticamente para `core` e `p06_operacao`. | Correspondencia direta entre os diagramas Draw.io e o banco fisico |
| **9** | **Acesso ao SQL Editor** | Abrir **SQL Editor** com o arquivo `sql/08_demonstracao.sql` ja carregado em abas organizadas. | Execucao em blocos numerados e isolados |

---

## Parte 3 — Manipulacao SQL e Relacionamentos em Tempo Real (Passos 10 a 14)

| Passo | Topico | Bloco em `08_demonstracao.sql` | Regra de negocio comprovada |
| :---: | :--- | :--- | :--- |
| **10** | **Consultas SQL (SELECT/JOIN/Views)** | Executar **Blocos 01, 02, 03, 04 e 05**. | Arquitetura 5 schemas/42 tabelas; historico de retrabalho P06; declarado vs conferido P12; retificacao encadeada P14; duplicidade e encaminhamentos P16. |
| **11** | **Insercao de registros (INSERT)** | Executar **Bloco 07** (parte `INSERT` em `p12_mudas.uso_muda_atividade`) dentro de transacao. | Aplicacao valida de 120 mudas dentro do saldo conferido de 180 (`DN-P12-04`). |
| **12** | **Atualizacao (UPDATE)** | No mesmo **Bloco 07**, mostrar `UPDATE core.atividade_manejo SET status = 'em_execucao' WHERE atividade_id = 5`. | Transicao valida de `liberada` -> `em_execucao` (`OBJ-06`). |
| **13** | **Exclusao controlada (DELETE)** | Executar **Operacao 08** de `sql/06_consultas_manipulacao.sql` (ou explicar que papeis de negocio nao possuem `DELETE` em historico — `DN-G09`). | Exclusao apenas controlada em testes/administracao; historico oficial e preservado. |
| **14** | **Relacionamentos entre tabelas** | Mostrar a integracao entre schemas nos **Blocos 02, 03 e 04** (`core.atividade_manejo` ligada a `p06_operacao`, `p12_mudas.uso_muda_atividade` e `p14_veterinario.restricao_veterinaria`). | Integridade referencial cruzada entre schemas sem duplicacao de dados. |

---

## Parte 4 — Seguranca, Papeis, RLS e Regras de Negocio (Passos 15 a 22)

| Passo | Topico | Bloco / Acao | Resultado esperado ao vivo |
| :---: | :--- | :--- | :--- |
| **15** | **Apresentar os papeis de usuarios** | Mostrar **Database > Roles** (`silvipro_gestor`, `silvipro_tecnico`, `silvipro_resp_tecnica`, `silvipro_operador`, `silvipro_produtor`, `silvipro_admin_org` com `Bypass RLS = false`) e explicar por que Marina e Dra. Livia nao tem role (`DD-G03`). | 6 papeis de negocio distintos dos papeis internos do Supabase (`anon`, `authenticated`, `service_role`). |
| **16** | **Alternar entre papeis** | Executar **Bloco 06**: `SET LOCAL ROLE silvipro_produtor; SET LOCAL app.current_pessoa_id = '5'; SELECT current_user;` | `current_user` muda de `postgres` para `silvipro_produtor`; RLS e ativado. |
| **17** | **Operacoes autorizadas** | No **Bloco 06** (Rafael consulta UP-01) e **Bloco 07** (Joao executa ATIV-05 e aplica mudas). | Rafael ve apenas UP-01 (0 linhas da UP-02); Joao executa dentro do saldo. |
| **18** | **Operacoes nao autorizadas** | Executar **Bloco 08** (Joao tenta conferir proprio servico) e **Bloco 09** (Helena tenta validar orientacao tecnica). | Ambas tentativas sao imediatamente recusadas pelo SGBD. |
| **19** | **Bloqueio de operacoes proibidas** | Mostrar mensagens reais `permission denied` dos Blocos 08 e 09 e executar **Bloco 13** (Tiago suspenso ve `0` linhas via RLS, mas autoria historica permanece). | Prova pratica de menor privilegio (`E02-P17`) e revogacao imediata sem apagar historico (`E02-P28`). |
| **20** | **Restricoes de integridade** | Executar **Bloco 11** (uso de item divergente) ou mencionar `TN-08`/`TN-09` (PK duplicada, FK inexistente, quantidade negativa). | SGBD bloqueia dados inconsistentes antes da gravacao. |
| **21** | **Cumprimento das regras de negocio** | Executar **Bloco 10** (restricao veterinaria vigente em P14 bloqueia liberacao em P06!) e **Bloco 12** (tentativa de reabrir atividade concluida bloqueada por `RN-P06-05`). | Triggers comprovam integracao real entre P14 e P06 e imutabilidade de encerramento. |
| **22** | **Resultados obtidos e encerramento** | Executar **Bloco 14** (base intacta) ou `sql/07_testes_validacao.sql` mostrando o placar `24 aprovados / 0 reprovados`, e apresentar a Matriz de Rastreabilidade. | Fechamento objetivo comprovando 100% de aderencia a documentacao original. |

---

## Parte 5 — Roteiro Alternativo de Contingencia (Sem Internet)

Caso a conexao com a internet falhe durante a apresentacao:
1. Informar ao professor o acionamento do plano de contingencia previsto na Secao 16.3.
2. Exibir os 6 diagramas diretamente da pasta local `diagramas/exportacoes/` (PNG em alta resolucao).
3. Se o notebook tiver o PostgreSQL local ativo (`silvipro_contingencia` restaurado via `backup/silvipro_backup_portavel.sql` + `sql/04_usuarios_permissoes.sql`), executar exatamente os mesmos 14 blocos de `sql/08_demonstracao.sql` no `psql` ou editor local — comportamento 100% identico ao Supabase.
4. Caso nao haja PostgreSQL local disponivel na maquina de apresentacao, exibir os logs reais previamente capturados em `evidencias/resultados/saida_06_consultas_manipulacao.txt`, `evidencias/resultados/saida_07_testes_validacao.txt` e as capturas de tela do Supabase salvas em `evidencias/`.
