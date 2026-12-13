# Roteiro de Apresentacao por Integrante — SilviPro Banco de Dados

**Equipe e Modulos:**
- **Vitoria:** P06 — Executar e conferir operacao de campo
- **Bruno:** P12 — Receber e conferir mudas florestais
- **Carlos:** P14 — Solicitar e incorporar parecer veterinario + Seguranca/Roles
- **Bernardo:** P16 — Analisar e encaminhar solicitacoes de atendimento + RLS Produtor + Validacao 24/24

**Duracao total estimada:** 22 a 25 minutos (10 min de Slides + 12 min ao vivo no Supabase + 2 min de encerramento).

---

## Preparacao Antes de Comecar (5 minutos antes)

Deixe abertas no navegador estas 4 abas fixas do projeto `silvipro-bd` (`sfiifrdmfrlnwhwylegr`):
1. **Aba 1 — Apresentacao (Slides Canva):** em tela cheia.
2. **Aba 2 — Table Editor:** https://supabase.com/dashboard/project/sfiifrdmfrlnwhwylegr/editor
3. **Aba 3 — Schema Visualizer:** https://supabase.com/dashboard/project/sfiifrdmfrlnwhwylegr/database/schemas
4. **Aba 4 — Notebook da Demonstracao (14 Blocos):** https://supabase.com/dashboard/project/sfiifrdmfrlnwhwylegr/explorer/notebook/8aec3c95-aefa-4bb9-92eb-f543cfae024c
5. **Aba 5 — Notebook da Validacao (24 Testes):** https://supabase.com/dashboard/project/sfiifrdmfrlnwhwylegr/explorer/notebook/9e2f699a-091c-48e0-bd90-4053bc3bb96d

*(Opcional para o momento do Carlos: deixar aberta tambem a aba de Roles em `https://supabase.com/dashboard/project/sfiifrdmfrlnwhwylegr/database/roles` e Policies em `https://supabase.com/dashboard/project/sfiifrdmfrlnwhwylegr/auth/policies`.)*

---

## PARTE 1 — SLIDES (Contextualizacao, Atores, Diagramas e Arquitetura — ~10 min)

| Slide | Tema | Responsavel | O que falar (pontos objetivos) | Tempo |
| :---: | :--- | :--- | :--- | :---: |
| **1** | Capa | **Bruno** | Apresentar o titulo do projeto, os 4 integrantes e o escopo: banco relacional em PostgreSQL + Supabase para os processos P06, P12, P14 e P16 do SilviPro. | 30s |
| **2** | O que e o SilviPro | **Bruno** | Explicar o problema atual no IAPS (acompanhamento silvipastoril disperso em cadernos/planilhas) e o objetivo central: historico rastreavel, autoria preservada e decisoes confiaveis. Citar brevemente o que fica fora do escopo (ERP, estoque comercial, prontuario clinico, modo offline). | 1 min |
| **3** | Atores e Permissoes (`Atores_Permissoes`) | **Vitoria** | Explicar os 6 papeis internos com conta no banco (`NOBYPASSRLS`) e destacar os 2 atores externos SEM conta no SGBD (Fornecedora de Mudas e Medica-Veterinaria externa), cuja autoria fica registrada em `core.pessoa`. | 1 min |
| **4** | Arquitetura e `DER_Integrado` | **Vitoria** | Explicar a arquitetura modular em 1 banco com 5 schemas e 42 tabelas em 3FN (`core` + 4 modulos). Justificar por que 5 schemas em 1 banco em vez de 4 bancos separados: mantem PK/FK integras sem duplicar entidades-ancora. | 1 min |
| **5** | Diagrama P06 (`DER_P6`) | **Vitoria** | Apresentar as 8 tabelas de `p06_operacao`: liberacao, execucao, participantes, suspensoes, evidencias, conferencia tecnica e avaliacao agronomica posterior. Destacar: identidade unica mesmo em retrabalho, separacao entre executor e conferente, e atividade concluida nao reabre. | 1 min 15s |
| **6** | Diagrama P12 (`DER_P12`) | **Bruno** | Apresentar as 8 tabelas de `p12_mudas`: fornecedores, lotes, documentos de origem, entregas, itens, conferencia de recebimento e uso em atividade. Destacar: confronto declarado vs conferido vs aplicado, bloqueio de item divergente e limite de saldo por trigger. | 1 min 15s |
| **7** | Diagrama P14 (`DER_P14`) | **Carlos** | Apresentar as 7 tabelas de `p14_veterinario`: solicitacao, parecer externo, manifestacoes versionadas, restricoes veterinarias e incorporacao. Destacar: autora externa separada do registrador, imutabilidade com retificacao encadeada e impacto direto da restricao veterinaria bloqueando o P06. | 1 min 15s |
| **8** | Diagrama P16 (`DER_P16`) | **Bernardo** | Apresentar as 6 tabelas de `p16_solicitacoes`: solicitacao, complementos, triagem tecnica, decisao institucional, encaminhamentos e providencia protetiva urgente. Destacar: triagem separada da decisao, duplicidade sem ciclos e bloqueio de cancelamento apos encaminhamento. | 1 min 15s |
| **9** | Integracao pelo Schema `core` | **Bernardo** | Amarrar os 4 modelos mostrando como conversam pelo `core`: mudas do P12 aplicadas no P06, restricao veterinaria do P14 travando o P06, e solicitacoes do P16 gerando visitas/ocorrencias na unidade. | 45s |
| **10** | Stack: PostgreSQL + Supabase | **Bruno** | Diferenciar motor vs plataforma: PostgreSQL garante ACID, triggers PL/pgSQL, roles e RLS; Supabase entrega nuvem gratuita, Table Editor, Schema Visualizer, SQL Editor e Notebooks. | 45s |
| **11** | Seguranca em 4 Camadas | **Carlos** | Resumir a defesa em profundidade: (1) `REVOKE PUBLIC` e zero `DELETE` em historico; (2) controle por coluna; (3) `FORCE RLS` com 34 politicas por organizacao, unidade e status ativo; (4) 9 triggers PL/pgSQL. | 45s |
| **12** | Transicao para o Ao Vivo | **Carlos** | Anunciar a passagem dos slides para o painel real do Supabase, onde cada integrante vai provar seu modulo na pratica na mesma ordem (P06 -> P12 -> P14 -> P16). | 15s |

---

## PARTE 2 — DEMONSTRACAO AO VIVO NO SUPABASE (~12 min)

### 1. Vitoria — Modulo P06 (Operacao de Campo) (~3 min)

**O que acessar no Supabase e como:**
1. **Aba Table Editor:**
   - No canto superior esquerdo, clique no seletor `schema: public` e mude para `core`.
   - Clique na tabela `atividade_manejo` e mostre as 6 atividades cadastradas com seus status (`concluida`, `aguardando_conferencia`, `suspensa`, `planejada`, `liberada`).
   - Troque o seletor de schema para `p06_operacao` e mostre rapidamente `registro_execucao` e `conferencia_execucao`.
2. **Aba Schema Visualizer:**
   - No seletor do topo, selecione `p06_operacao` para mostrar as tabelas e linhas de PK/FK geradas automaticamente pelo PostgreSQL (correspondencia direta com o `DER_P6`).
3. **Aba Notebook `SilviPro - Demonstracao Pratica (14 Blocos)`:**
   - Clique em **Run** na celula **Bloco 01** -> mostrar os 5 schemas somando exatamente 42 tabelas.
   - Clique em **Run** na celula **Bloco 02** -> mostrar a `ATIV-2026-001` com 2 passagens (`servico_novo` devolvida para retrabalho + `retrabalho` concluida), provando identidade unica sem duplicar atividade.
   - Clique em **Run** na celula **Bloco 08 [ERRO ESPERADO]** -> mostrar o erro real `permission denied for table conferencia_execucao` (operador Joao nao pode aprovar o proprio servico).
   - Clique em **Run** na celula **Bloco 12 [ERRO ESPERADO]** -> mostrar a trigger bloqueando a reabertura de atividade ja concluida (`RN-P06-05`).

**Passagem de fala:** *"Com o P06 provado, passo para o Bruno mostrar o controle de mudas do P12 e como ele se integra as atividades de campo."*

---

### 2. Bruno — Modulo P12 (Mudas Florestais) (~3 min)

**O que acessar no Supabase e como:**
1. **Aba Table Editor:**
   - No seletor de schema do canto superior esquerdo, troque para `p12_mudas`.
   - Abra `item_entrega` e aponte a separacao entre `quantidade_declarada` (fornecedor) e `quantidade_conferida_disponivel` (conferencia tecnica), alem do item 2 marcado como `divergente`.
2. **Aba Schema Visualizer:**
   - Selecione `p12_mudas` para mostrar o encadeamento `fornecedor -> entrega_mudas -> item_entrega -> uso_muda_atividade`.
3. **Aba Notebook `SilviPro - Demonstracao Pratica (14 Blocos)`:**
   - Clique em **Run** na celula **Bloco 03** -> mostrar a View `vw_saldo_uso_mudas_conferidas` (item 1: 500 declaradas, 480 conferidas, 300 aplicadas, saldo atual 180; item 2: divergente com 0 disponivel).
   - Clique em **Run** na celula **Bloco 07** -> mostrar uma transacao DML real (`UPDATE` + `INSERT`) onde o operador Joao inicia a `ATIV-05` e aplica 120 mudas do item 1, reduzindo o saldo ao vivo de 180 para 60 (e destacando que o `ROLLBACK` ao final mantem a base limpa).
   - Clique em **Run** na celula **Bloco 11 [ERRO ESPERADO]** -> mostrar a trigger bloqueando o uso de mudas do item 2 por estar em situacao `divergente` (`RN-P12-02`).

**Passagem de fala:** *"Agora o Carlos mostra o P14, os papeis de seguranca no Supabase e o bloqueio integrado de restricao veterinaria sobre o P06."*

---

### 3. Carlos — Modulo P14 (Parecer Veterinario) + Seguranca e Roles (~3 min 30s)

**O que acessar no Supabase e como:**
1. **Aba Table Editor:**
   - Troque o seletor de schema para `p14_veterinario`.
   - Abra `manifestacao_parecer` (mostrar as 2 emissoes encadeadas, sem sobrescrita) e `restricao_veterinaria` (mostrar a restricao vigente no Lote B01).
2. **Painel de Seguranca (Menu esquerdo):**
   - Acesse **Database > Roles** (`.../database/roles`): mostrar os 6 papeis `silvipro_*` configurados com `Bypass RLS = false`, reforcando que Marina e Dra. Livia nao possuem role no SGBD.
   - Acesse **Authentication > Policies** (`.../auth/policies`): trocar o schema no filtro para `core` ou `p14_veterinario` para mostrar `RLS Enabled` e as politicas `pol_*` ativas.
3. **Aba Notebook `SilviPro - Demonstracao Pratica (14 Blocos)`:**
   - Clique em **Run** na celula **Bloco 04** -> mostrar o JOIN do P14 separando autora externa (`Dra. Livia Moreira`) do registrador interno (`Marcelo Costa`) e o encadeamento da retificacao (`numero_emissao` 1 e 2).
   - Clique em **Run** na celula **Bloco 09 [ERRO ESPERADO]** -> mostrar `permission denied for table versao_orientacao` quando a Gestora Helena tenta validar orientacao tecnica (competencia exclusiva da RT Camila).
   - Clique em **Run** na celula **Bloco 10 [ERRO ESPERADO — Destaque de Integracao]** -> mostrar a Gestora Helena tentando liberar `ATIV-04` sobre o Lote B01 e sendo bloqueada pela trigger cruzada devido a restricao veterinaria vigente no P14 (`DN-P14-05`).
   - Clique em **Run** nas celulas **Bloco 13A e Bloco 13B** -> mostrar que o operador suspenso Tiago (`pessoa_id = 10`) enxerga **0 linhas** via RLS (`13A`), mas sua autoria historica permanece preservada em `execucao_participante` (`13B`).

**Passagem de fala:** *"Para fechar a demonstracao no banco, o Bernardo apresenta o P16, o isolamento por unidade do produtor via RLS e a bateria final de 24 testes."*

---

### 4. Bernardo — Modulo P16 (Solicitacoes) + RLS Produtor + Validacao 24/24 (~3 min)

**O que acessar no Supabase e como:**
1. **Aba Table Editor:**
   - Troque o seletor de schema para `p16_solicitacoes` e abra `solicitacao_atendimento` (mostrar as 5 solicitacoes: `SOL-01` encaminhada, `SOL-02` duplicada, `SOL-03` com protecao urgente, `SOL-04` da unidade alheia `UP-02` e `SOL-05` recusada).
2. **Aba Notebook `SilviPro - Demonstracao Pratica (14 Blocos)`:**
   - Clique em **Run** na celula **Bloco 05** -> mostrar a View `vw_painel_triagem_encaminhamentos` consolidando triagem, duplicidade e encaminhamentos.
   - Clique em **Run** na celula **Bloco 06** -> demonstrar o RLS na pratica com `SET LOCAL ROLE silvipro_produtor` (`pessoa_id = 5`, Rafael Souza): `papel_ativo = silvipro_produtor` exibindo apenas solicitacoes da `UP-01` e ocultando silenciosamente a `SOL-04` da `UP-02`.
   - Clique em **Run** na celula **Bloco 14** -> comprovar que, apos toda a demonstracao, a volumetria da base permanece 100% intacta.
3. **Aba Notebook `SilviPro - Validacao Automatizada (24 Testes)`:**
   - Clique em **Run** na celula unica da bateria de testes -> mostrar a matriz real retornada pelo PostgreSQL com os **9 testes positivos (`TP-01..TP-09`) e 15 testes negativos (`TN-01..TN-15`) todos com status `APROVADO`**.

---

## PARTE 3 — ENCERRAMENTO NOS SLIDES (~1 min 30s)

| Slide | Tema | Responsavel | O que falar | Tempo |
| :---: | :--- | :--- | :--- | :---: |
| **13** | Resultados da Validacao (24/24) | **Bernardo** | Conectar o que acabou de rodar no Supabase com o placar consolidado (24/24 aprovados, 0 reprovados, 0 erros/alertas no Security Advisor). | 45s |
| **14** | Conclusao e Encerramento | **Carlos** (ou todos) | Fechar destacando os 3 pilares entregues (modelagem 3FN, seguranca comprovada no motor PostgreSQL e reprodutibilidade/contingencia offline) e abrir para perguntas do professor. | 45s |

---

## Contingencia Rapida (se a internet cair)

1. Mostrar os diagramas em alta resolucao da pasta local `diagramas/exportacoes/png/`.
2. Se houver PostgreSQL local ativo, rodar os mesmos 14 blocos de `backup/contingencia_offline/sql/08_demonstracao.sql`.
3. Caso contrario, apresentar os logs reais ja validados em `evidencias/resultados/saida_06_consultas_manipulacao.txt` e `evidencias/resultados/saida_07_testes_validacao.txt`.
