# Roteiro Elaborado de Apresentação — SilviPro Banco de Dados

**Equipe e Módulos (alinhado ao Slide SilviPro — 14 slides):**
- **Bruno:** Abertura (**Slides 1 e 2**), **P12 — Negócio + DER (Slides 7 e 8)**, Ferramentas/Transição para o Ao Vivo (**Slide 13**) e **Demo P12 no Supabase**
- **Vitória:** Objetivo do Projeto (**Slide 4**), **P06 — Negócio + DER (Slides 5 e 6)** e **Demo P06 + Arquitetura 5 Schemas no Supabase**
- **Carlos:** Personagens e Papéis (**Slide 3**), **P14 — Negócio + DER (Slides 9 e 10)**, **Demo P14 + Roles/Policies/Segurança no Supabase** e Encerramento (**Slide 14**)
- **Bernardo:** **P16 — Negócio + DER (Slides 11 e 12)** e **Demo P16 + RLS Produtor + Validação 24/24 no Supabase**

**Duração estimada:** 22 a 25 minutos (11 min de Slides + 12 min ao vivo no Supabase + 1 min de Encerramento).

---

## Preparação Antes de Começar (5 minutos antes)

Deixe 5 abas fixas abertas no navegador (projeto `silvipro-bd` / `sfiifrdmfrlnwhwylegr`):
1. **Aba 1 — Slides (Canva / PDF):** em tela cheia (14 slides).
2. **Aba 2 — Table Editor:** https://supabase.com/dashboard/project/sfiifrdmfrlnwhwylegr/editor
3. **Aba 3 — Schema Visualizer:** https://supabase.com/dashboard/project/sfiifrdmfrlnwhwylegr/database/schemas
4. **Aba 4 — Notebook Demonstração (14 Blocos):** https://supabase.com/dashboard/project/sfiifrdmfrlnwhwylegr/explorer/notebook/8aec3c95-aefa-4bb9-92eb-f543cfae024c
5. **Aba 5 — Notebook Validação (24 Testes):** https://supabase.com/dashboard/project/sfiifrdmfrlnwhwylegr/explorer/notebook/9e2f699a-091c-48e0-bd90-4053bc3bb96d

*(Dica: para o menu Explorer/Notebooks aparecer na barra lateral do Supabase, clique no avatar no topo direito -> Feature Previews -> ative Explorer/Notebooks, ou abra direto os links das abas 4 e 5 acima.)*

---

## PARTE 1 — SLIDES E COMO APRESENTAR CADA ETAPA (~11 min)

### Sequência Geral dos Slides 1 a 13

| Slide | Tema | Responsável | Tempo | Objetivo principal da fala |
| :---: | :--- | :--- | :---: | :--- |
| **1** | Capa (`SilviPro — Projeto de Banco de Dados`) | **Bruno** | 30s | Apresentar o projeto, os integrantes e o escopo nos 4 modelos de negócio (P06, P12, P14 e P16). |
| **2** | O que é o SilviPro e qual problema resolve | **Bruno** | 45s | Explicar o cenário no IAPS (cadernos, planilhas e mensagens dispersas), os objetivos do sistema (rastreabilidade, histórico imutável, separação de papéis) e delimitar o fora do escopo (ERP, compras, estoque comercial, prontuário clínico). |
| **3** | Personagens do SilviPro e Papéis no SGBD | **Carlos** | 1m00s | Apresentar os 6 personagens internos (Helena, Marcelo, Camila, João, Rafael/Clara e Lucas) com papéis PostgreSQL `NOBYPASSRLS` e os 2 externos sem conta no SGBD (Marina Lopes e Dra. Lívia Moreira). |
| **4** | Objetivo do Projeto de Banco de Dados | **Vitória** | 45s | Mostrar o pipeline da entrega em 4 etapas: (01) Modelagem de Negócio UML 2.5 no Draw.io; (02) 4 DERs integrados em 5 schemas e 42 tabelas em 3FN; (03) Implementação e segurança no PostgreSQL/Supabase (roles, 34 políticas RLS e 9 triggers); (04) Validação com 8 DML e 24 testes. |
| **5** | P06 — Processo de Negócio (UML 2.5) | **Vitória** | 45s | Seguir o guia do Fluxo de Negócio P06 abaixo. |
| **6** | P06 — DER (`DER_P6`) | **Vitória** | 1m00s | Seguir o guia do DER P06 abaixo. |
| **7** | P12 — Processo de Negócio (UML 2.5) | **Bruno** | 45s | Seguir o guia do Fluxo de Negócio P12 abaixo. |
| **8** | P12 — DER (`DER_P12`) | **Bruno** | 1m00s | Seguir o guia do DER P12 abaixo. |
| **9** | P14 — Processo de Negócio (UML 2.5) | **Carlos** | 45s | Seguir o guia do Fluxo de Negócio P14 abaixo. |
| **10** | P14 — DER (`DER_P14`) | **Carlos** | 1m00s | Seguir o guia do DER P14 abaixo. |
| **11** | P16 — Processo de Negócio (UML 2.5) | **Bernardo** | 45s | Seguir o guia do Fluxo de Negócio P16 abaixo. |
| **12** | P16 — DER (`DER_P16`) | **Bernardo** | 1m00s | Seguir o guia do DER P16 abaixo. |
| **13** | Ferramentas e Tecnologias Utilizadas + Transição ao Vivo | **Bruno** | 45s | Diferenciar motor (PostgreSQL: ACID, PK/FK/CHECK, triggers PL/pgSQL, roles nativos e RLS) vs plataforma (Supabase: nuvem, Table Editor, Schema Visualizer, SQL Editor/Notebooks e Roles/Policies), citar o Draw.io (UML 2.5 e DER) e anunciar a ida ao vivo para o painel do Supabase na ordem P06 -> P12 -> P14 -> P16. |

---

### Guia Passo a Passo: Como Apresentar Cada Processo (Negócio + DER)

#### Personagens e Papéis (Slide 3 — Carlos)
1. **Personagens internos (com role no SGBD):** comece destacando os **6 personagens internos** que possuem `ROLE` nativo no PostgreSQL com `NOBYPASSRLS`: Helena Duarte (`silvipro_gestor`), Marcelo (`silvipro_tecnico`), Camila (`silvipro_resp_tecnica`), João (`silvipro_operador`), Rafael/Clara (`silvipro_produtor`) e Lucas (`silvipro_admin_org`). Ressalte a separação de autoridade (operador executa, mas não aprova; gestor libera, mas não valida orientação técnica; admin gerencia contas, mas não altera dados técnicos).
2. **Atores externos sem login:** destaque **Marina Lopes** (fornecedora de mudas) e **Dra. Lívia Moreira** (médica-veterinária externa). Elas atuam fora do SGBD — sem conta nem `CREATE ROLE` —, mas sua autoria profissional fica preservada em `core.pessoa`, separada de quem lançou o registro.

#### Objetivo do Projeto e Arquitetura Modular (Slide 4 — Vitória)
1. **Pipeline da entrega e 5 schemas:** explique que o trabalho percorreu todas as camadas do projeto de banco de dados — da modelagem de processos UML 2.5 aos 4 DERs integrados em **1 banco com 5 schemas (`core`, `p06_operacao`, `p12_mudas`, `p14_veterinario` e `p16_solicitacoes`) e 42 tabelas em 3FN** — evitando duplicar entidades-âncora (`organizacao`, `unidade_produtiva`, `pessoa`, `lote_animal`, `atividade_manejo`).

#### P06 — Executar e Conferir Operação de Campo (Slides 5 e 6 — Vitória)
1. **Slide 5 (Negócio UML 2.5):** explique o que é o P06 no mundo real: acompanha a execução física de uma atividade de manejo já liberada, registrando impedimentos, suspensões, conferência técnica independente e eventuais retrabalhos. Aponte rapidamente o fluxo nas raias do diagrama: Helena libera (ou cancela antes do início) -> João executa com evidências (ou suspende se houver risco) -> Marcelo confere de forma independente (com apoio de Camila/Lívia se necessário) -> conclusão definitiva ou devolução para retrabalho.
2. **Slide 6 (`DER_P6`):**
   - **Ponto de partida (`core.atividade_manejo`):** atividade planejada ligada à orientação (`core.versao_orientacao`).
   - **Autorização (`liberacao_atividade`):** dupla confirmação antes do campo.
   - **Execução (`registro_execucao` + satélites):** cada passagem física (serviço novo ou retrabalho) gera uma linha própria mantendo a mesma atividade, vinculada a `execucao_participante`, `evidencia_execucao` e `suspensao_atividade`.
   - **Conferência (`conferencia_execucao`) e pós-campo (`avaliacao_agronomica_posterior`):** conferência separada feita pelo técnico (nunca pelo operador); atividade concluída não reabre e avaliação agronômica ocorre em ciclo posterior.

#### P12 — Receber e Conferir Mudas Florestais (Slides 7 e 8 — Bruno)
1. **Slide 7 (Negócio UML 2.5):** explique o que é o P12: controla a chegada física de mudas na unidade produtiva, separando o que o viveiro declarou do que a equipe efetivamente conferiu e aprovou para uso em campo. Percorra o fluxo: Marina entrega e declara lote/origem -> João recebe e conta -> Marcelo confere documentos e condição física -> material conforme segue para uso; divergência bloqueia e sobe para decisão técnica de Camila (substituição ou aproveitamento).
2. **Slide 8 (`DER_P12`):**
   - **Origem (`fornecedor`, `lote_mudas`, `registro_origem`):** identifica o viveiro, o lote único por fornecedor e os documentos declarados.
   - **Chegada (`entrega_mudas`, `item_entrega`, `item_entrega_documento`):** suporta entregas parciais do mesmo lote em dias diferentes e liga documentos N:N.
   - **Separação declarado vs conferido (`conferencia_recebimento`):** quantidade declarada separada da conferida; divergência gera ocorrência e bloqueia aplicação até decisão da RT.
   - **Ponte com o P06 (`uso_muda_atividade`):** liga o item conferido à `core.atividade_manejo`, com trigger impedindo usar item divergente ou exceder o saldo conferido.

#### P14 — Solicitar e Incorporar Parecer Veterinário (Slides 9 e 10 — Carlos)
1. **Slide 9 (Negócio UML 2.5):** explique o que é o P14: formaliza pedidos delimitados de esclarecimento veterinário sobre lotes animais ou ocorrências, registra o parecer externo com versionamento imutável e aplica restrições operacionais sobre atividades de campo. Percorra o fluxo: Marcelo solicita sobre o alvo -> Dra. Lívia analisa e emite parecer (ou nova emissão retificadora, sem apagar a anterior) com eventuais restrições -> Camila incorpora em orientações e Helena acompanha o bloqueio operacional no P06.
2. **Slide 10 (`DER_P14`):**
   - **Pedido (`solicitacao_parecer` e `solicitacao_parecer_alvo`):** aponta lotes animais ou ocorrências sem transformar o sistema em prontuário clínico completo.
   - **Parecer externo (`parecer_veterinario` + `parecer_solicitacao_vinculo`):** `autora_profissional_id` aponta para Dra. Lívia em `core.pessoa`, separado do registrador interno.
   - **Versionamento imutável (`manifestacao_parecer`):** destaque o **auto-relacionamento** (`manifestacao_anterior_id`) protegido por trigger que bloqueia sobrescrita.
   - **Restrição e impacto (`restricao_veterinaria` e `incorporacao_parecer`):** restrição vigente sobre `core.lote_animal` bloqueia automaticamente novas liberações no P06.

#### P16 — Analisar e Encaminhar Solicitações de Atendimento (Slides 11 e 12 — Bernardo)
1. **Slide 11 (Negócio UML 2.5):** explique o que é o P16: organiza a entrada de demandas técnicas dos produtores, diferenciando urgência imediata, checagem de duplicidade, triagem técnica preliminar, decisão institucional e múltiplos encaminhamentos. Percorra o fluxo: Rafael/Clara abrem a demanda -> Helena aciona proteção imediata se houver risco -> Marcelo verifica duplicidade, pede complemento (se necessário) e faz triagem técnica -> Helena registra decisão institucional e destina encaminhamentos (visita, ocorrência ou atividade).
2. **Slide 12 (`DER_P16`):**
   - **Entrada (`solicitacao_atendimento`) e diálogo (`complemento_solicitacao`):** destaque o **auto-relacionamento** (`solicitacao_referencia_id`) para duplicidade sem apagar o pedido e sem ciclos (`A -> B -> A`).
   - **Urgência (`providencia_protetiva_urgente`):** ações emergenciais registradas antes mesmo da decisão final.
   - **Triagem vs decisão (`triagem_atendimento` vs `decisao_atendimento`):** separação estrutural entre análise técnica (com histórico de vigência) e decisão institucional da gestora.
   - **Desdobramentos (`encaminhamento_atendimento`):** uma solicitação aceita pode gerar múltiplos encaminhamentos independentes para `core.visita_tecnica`, `core.ocorrencia_campo` ou `core.atividade_manejo`, sem cancelamento retroativo após encaminhada.

#### Ferramentas e Transição ao Vivo (Slide 13 — Bruno)
- Destaque que o **PostgreSQL** entrega o rigor relacional (ACID, integridade PK/FK/CHECK, triggers PL/pgSQL, roles nativos e RLS) enquanto o **Supabase** entrega o ambiente gerenciado em nuvem (Table Editor, Schema Visualizer, SQL Editor/Notebooks e painel de Roles/Policies), complementados pelo **Draw.io** (diagramas UML 2.5 e DER).
- **Passagem de fala (Bruno -> Vitória):** *"Agora saímos dos slides e vamos provar tudo ao vivo no Supabase, começando pela Vitória com a estrutura de schemas e o módulo P06."*

---

## PARTE 2 — DEMONSTRAÇÃO AO VIVO NO SUPABASE (AÇÃO POR AÇÃO — ~12 min)

### 1. Vitória — Arquitetura 5 Schemas + Módulo P06 (Operação de Campo) (~3 min)

| Passo | Ação / Clique no Supabase | O que essa ação/objeto representa e faz | O que vai aparecer na tela e o que falar ao professor |
| :---: | :--- | :--- | :--- |
| **1.1** | **Aba Table Editor:** clicar no seletor `schema: public` (topo esquerdo) e trocar para `core` | O Supabase abre por padrão no schema `public`. Deixamos `public` vazio de propósito por segurança e organização modular, isolando os dados em 5 schemas próprios com `PUBLIC` revogado. | Mostra as **13 tabelas** do núcleo compartilhado (`organizacao`, `unidade_produtiva`, `pessoa`, `atividade_manejo`, etc.). Falar: *"Nosso banco não joga tabelas em `public`; organizamos em 5 schemas modulares com acesso de `PUBLIC` revogado."* |
| **1.2** | Ainda em `core`, clicar na tabela `atividade_manejo` | Entidade-âncora compartilhada entre P06, P12 e P14 que guarda o cadastro e o estado oficial de cada atividade de manejo (`OBJ-06`). | Aparecem **6 atividades** (`ATIV-2026-001` `concluida`, `002` `aguardando_conferencia`, `003` `suspensa`, `004` `planejada`, `005` `liberada`, `006` `planejada`). Falar: *"Aqui vemos todos os estados reais da máquina de estados da atividade."* |
| **1.3** | Trocar seletor de schema para `p06_operacao` e abrir `registro_execucao` e `conferencia_execucao` | `registro_execucao` guarda cada passagem física de campo (serviço novo ou retrabalho); `conferencia_execucao` guarda a avaliação técnica independente feita pelo técnico. | Em `registro_execucao` aparecem **4 execuções** (duas da mesma `ATIV-2026-001`: `servico_novo` e `retrabalho`); em `conferencia_execucao` aparecem **2 conferências** (`devolvida_retrabalho` e `concluida`). Falar: *"Execução e conferência ficam em tabelas distintas para preservar histórico e separar papéis."* |
| **1.4** | **Aba Schema Visualizer:** selecionar `p06_operacao` no topo | Ferramenta nativa do Supabase que lê diretamente o catálogo do PostgreSQL e desenha as tabelas e linhas de chave estrangeira (PK/FK) em tempo real. | Mostra o grafo relacional de `p06_operacao`. Falar: *"Isso comprova correspondência exata entre o nosso `DER_P6` desenhado no Draw.io e o banco físico criado no PostgreSQL."* |
| **1.5** | **Aba Notebook Demonstração:** clicar em **Run** no **Bloco 01** | Consulta o catálogo padrão `information_schema.tables` agrupando por schema para auditar a estrutura real criada no banco. | Retorna **5 linhas**: `core` (13), `p06_operacao` (8), `p12_mudas` (8), `p14_veterinario` (7) e `p16_solicitacoes` (6), somando **42 tabelas**. Falar: *"Confirmamos ao vivo os 5 schemas e 42 tabelas em 3FN."* |
| **1.6** | Clicar em **Run** no **Bloco 02** | Executa um `JOIN` entre `core.atividade_manejo`, `p06_operacao.registro_execucao` e `p06_operacao.conferencia_execucao` filtrando `ATIV-2026-001`. | Retorna **2 linhas** da mesma `ATIV-2026-001`: a 1ª (`servico_novo`) devolvida para retrabalho e a 2ª (`retrabalho`) concluída. Falar: *"Provamos identidade única da atividade mesmo quando há retrabalho, sem duplicar cadastro."* |
| **1.7** | Clicar em **Run** no **Bloco 08** `[ERRO ESPERADO]` | Abre transação, alterna o papel de `postgres` para `silvipro_operador` (`SET LOCAL ROLE`) simulando o operador João (`pessoa_id = 3`) e tenta inserir em `conferencia_execucao`. | Retorna erro real do PostgreSQL: `permission denied for table conferencia_execucao`. Falar: *"Esse erro é proposital: prova o controle por `GRANT` — o operador não tem permissão para aprovar o próprio trabalho."* |
| **1.8** | Clicar em **Run** no **Bloco 12** `[ERRO ESPERADO]` | Tenta executar `UPDATE core.atividade_manejo SET status = 'planejada'` na `ATIV-2026-001` que já está `concluida`. | Retorna erro da trigger: `RN-P06-05 violada: atividade ATIV-2026-001 em status "concluida" e definitiva...`. Falar: *"Mesmo com papel administrativo, a trigger protege o encerramento definitivo da atividade."* |

**Passagem de fala (Vitória -> Bruno):** *"Com a arquitetura e as regras do P06 comprovadas, passo para o Bruno mostrar o controle de mudas do P12 e a integração com o campo."*

---

### 2. Bruno — Módulo P12 (Mudas Florestais) (~3 min)

| Passo | Ação / Clique no Supabase | O que essa ação/objeto representa e faz | O que vai aparecer na tela e o que falar ao professor |
| :---: | :--- | :--- | :--- |
| **2.1** | **Aba Table Editor:** trocar o seletor de schema para `p12_mudas` e abrir `item_entrega` | Tabela que registra cada lote/espécie recebido fisicamente na fazenda, separando em colunas distintas o que o viveiro declarou (`quantidade_declarada`) do que a equipe conferiu como apto (`quantidade_conferida_disponivel`). | Aparecem **4 itens**: Item 1 (`Eucalyptus`, 500 declaradas / 480 conferidas); Item 2 (`Ipê-roxo`, 100 declaradas / 0 conferidas — `divergente`); Item 3 (entrega parcial do mesmo lote de eucalipto, 200/200); Item 4 (`Corymbia`, proposta substituta `pendente`). Falar: *"O sistema nunca assume que o declarado pelo fornecedor está disponível para plantio."* |
| **2.2** | **Aba Schema Visualizer:** selecionar `p12_mudas` | Exibe as chaves estrangeiras físicas ligando procedência, entrega, conferência e aplicação em campo. | Mostra a cadeia `fornecedor -> entrega_mudas -> item_entrega -> conferencia_recebimento` e `uso_muda_atividade`. Falar: *"Aqui vemos a rastreabilidade completa da muda do viveiro até a atividade de campo."* |
| **2.3** | **Aba Notebook Demonstração:** clicar em **Run** no **Bloco 03** | Consulta a View segura `p12_mudas.vw_saldo_uso_mudas_conferidas` (`security_invoker = true`), que consolida declarado, conferido, já aplicado e saldo restante sem transformar o sistema em ERP comercial. | Retorna os **4 itens** com o cálculo exato: Item 1 tem `500` declaradas, `480` conferidas, `300` já utilizadas na ATIV-01 e saldo de **180 mudas**; Item 2 aparece `divergente` com saldo `0`. Falar: *"A view calcula em tempo real quanto ainda pode ser plantado a partir do saldo conferido."* |
| **2.4** | Clicar em **Run** no **Bloco 07** `[DML + ROLLBACK]` | Transação atômica assumindo o papel `silvipro_operador` (João): executa `UPDATE` passando a `ATIV-05` de `liberada` para `em_execucao`, executa `INSERT` aplicando **120 mudas** do Item 1, consulta o saldo atualizado e reverte com `ROLLBACK`. | Mostra o saldo do Item 1 cair ao vivo de **180** para **60 mudas** (`total_utilizado_campo` sobe de `300` para `420`). Falar: *"Demonstramos DML real (UPDATE + INSERT) dentro do saldo autorizado e usando `ROLLBACK` para manter a base intacta após o teste."* |
| **2.5** | Clicar em **Run** no **Bloco 11** `[ERRO ESPERADO]` | Como `silvipro_operador`, tenta dar `INSERT` em `uso_muda_atividade` usando 10 mudas do **Item 2** (que está em situação `divergente`). | Retorna erro real da trigger: `RN-P12-02 / DN-P12-05 violada: item de entrega 2 esta em situacao "divergente"`. Falar: *"O próprio banco impede que mudas com problema na conferência sejam plantadas antes de liberação técnica."* |

**Passagem de fala (Bruno -> Carlos):** *"Agora o Carlos mostra o P14, a configuração real de Roles e Policies no Supabase e o bloqueio integrado de restrição veterinária sobre o P06."*

---

### 3. Carlos — Módulo P14 (Parecer Veterinário) + Roles e Segurança (~3m30s)

| Passo | Ação / Clique no Supabase | O que essa ação/objeto representa e faz | O que vai aparecer na tela e o que falar ao professor |
| :---: | :--- | :--- | :--- |
| **3.1** | **Aba Table Editor:** trocar seletor de schema para `p14_veterinario` e abrir `manifestacao_parecer` e `restricao_veterinaria` | `manifestacao_parecer` guarda cada emissão versionada do parecer (sem sobrescrever emissões anteriores); `restricao_veterinaria` registra restrições sanitárias/manejo sobre lotes animais. | Em `manifestacao_parecer` aparecem **2 emissões**: Emissão 1 (`vigente = false`) e Emissão 2 (`manifestacao_anterior_id = 1`, `vigente = true`). Em `restricao_veterinaria` aparecem **2 restrições**: uma `vigente` no Lote B01 e outra `cessada`. Falar: *"Retificações geram nova linha encadeada; nada é apagado."* |
| **3.2** | **Menu esquerdo > Database > Roles** (`.../database/roles`) | Exibe os papéis (roles) criados diretamente no PostgreSQL, separados dos papéis internos da infraestrutura Supabase (`anon`, `authenticated`, `service_role`). | Mostra os **6 papéis** `silvipro_*` todos com **Bypass RLS = false** (`NOBYPASSRLS`). Falar: *"Os 6 papéis de negócio são nativos do PostgreSQL e nunca ignoram RLS; repare que Marina e Dra. Lívia não aparecem aqui porque são atores externos sem conta no banco."* |
| **3.3** | **Menu esquerdo > Authentication > Policies** (`.../auth/policies`) -> trocar filtro para `core` ou `p14_veterinario` | Mostra o painel de Row Level Security (RLS) ativo nas tabelas do projeto, controlando linha a linha quem pode ver ou gravar registros. | Exibe **RLS Enabled** e as políticas `pol_*` filtrando organização, unidade vinculada e participação ativa. Falar: *"Temos 34 políticas com `FORCE RLS`, controle por coluna, revogação de `PUBLIC` e zero `DELETE` sobre histórico operacional."* |
| **3.4** | **Aba Notebook Demonstração:** clicar em **Run** no **Bloco 04** | Executa `JOIN` entre `parecer_veterinario`, `manifestacao_parecer`, `core.pessoa` e `core.participacao_organizacional`. | Retorna as **2 emissões** mostrando explicitamente `autora_externa = Dra. Livia Moreira` separada de `registrador_interno = Marcelo Costa`, com `manifestacao_anterior_id = 1`. Falar: *"Comprovamos separação entre autoria profissional externa e quem lançou o documento no sistema."* |
| **3.5** | Clicar em **Run** no **Bloco 09** `[ERRO ESPERADO]` | Alterna para `silvipro_gestor` (Helena) e tenta executar `UPDATE core.versao_orientacao SET status = 'validada'`. | Retorna erro: `permission denied for table versao_orientacao`. Falar: *"Mesmo sendo gestora, Helena não pode aprovar orientação técnica — essa permissão em nível de coluna é exclusiva da Responsável Técnica Camila."* |
| **3.6** | Clicar em **Run** no **Bloco 10** `[ERRO ESPERADO — INTEGRAÇÃO P14 -> P06]` | Como `silvipro_gestor` (Helena), tenta inserir liberação para a `ATIV-2026-004`, que atua sobre o **Lote B01** (que possui restrição veterinária vigente da Dra. Lívia). | Retorna erro da trigger cruzada: `DN-P14-05 / E08-P07 violada: existe(m) 1 restricao(oes) veterinaria(s) vigente(s)...`. Falar: *"Este é o ponto alto da integração: um registro do módulo P14 bloqueia automaticamente uma operação no módulo P06 diretamente no motor do banco."* |
| **3.7** | Clicar em **Run** nos **Blocos 13A e 13B** | **13A:** alterna para `silvipro_operador` simulando Tiago (`pessoa_id = 10`, participação `suspensa`) e conta quantas atividades ele vê. **13B:** consulta `execucao_participante` como admin para checar o histórico passado de Tiago. | **13A** retorna **`0`** (bloqueio instantâneo por RLS); **13B** retorna **1 linha** com `Tiago`, `status = suspensa` e sua participação na execução antiga. Falar: *"Ao suspender um colaborador, o acesso cai para zero na hora, mas a autoria histórica permanece intacta."* |

**Passagem de fala (Carlos -> Bernardo):** *"Para concluir a demonstração prática, o Bernardo apresenta o P16, o isolamento de propriedade do produtor via RLS e a bateria final de 24 testes."*

---

### 4. Bernardo — Módulo P16 (Solicitações) + RLS Produtor + Validação 24/24 (~3 min)

| Passo | Ação / Clique no Supabase | O que essa ação/objeto representa e faz | O que vai aparecer na tela e o que falar ao professor |
| :---: | :--- | :--- | :--- |
| **4.1** | **Aba Table Editor:** trocar seletor de schema para `p16_solicitacoes` e abrir `solicitacao_atendimento` | Tabela principal de entrada de demandas técnicas enviadas por produtores ou equipe, com controle de status, unidade e duplicidade (`solicitacao_referencia_id`). | Mostra **5 solicitações**: `SOL-01` (`encaminhada`), `SOL-02` (`duplicada` apontando `ref = 1`), `SOL-03` (`aguardando_complemento`), `SOL-04` (`recebida`, da unidade `UP-02`) e `SOL-05` (`recusada`). Falar: *"Note especialmente a `SOL-04` da unidade 2 — vamos provar agora que o produtor da unidade 1 não consegue vê-la."* |
| **4.2** | **Aba Notebook Demonstração:** clicar em **Run** no **Bloco 05** | Consulta a View `p16_solicitacoes.vw_painel_triagem_encaminhamentos`, que cruza solicitação, triagem, decisão, quantidade de encaminhamentos e providências urgentes. | Exibe o painel consolidado das **5 solicitações** (mostrando 2 encaminhamentos independentes na `SOL-01` e 1 proteção urgente na `SOL-03`). Falar: *"Uma única solicitação gera múltiplos encaminhamentos sem perder rastreabilidade."* |
| **4.3** | Clicar em **Run** no **Bloco 06** `[RLS NA PRÁTICA]` | Alterna o papel para `silvipro_produtor` (`SET LOCAL ROLE`) com `app.current_pessoa_id = '5'` (Rafael Souza, vinculado apenas à `UP-01`) e consulta `solicitacao_atendimento` sem nenhum `WHERE`. | Mostra `papel_ativo = silvipro_produtor` e retorna apenas as **4 solicitações da `unidade_id = 1`** — a `SOL-04` da `unidade_id = 2` desaparece automaticamente (0 linhas vazadas). Falar: *"Sem nenhum filtro `WHERE` na consulta, o RLS isola automaticamente os dados de cada propriedade."* |
| **4.4** | Clicar em **Run** no **Bloco 14** | Conta os registros finais nas tabelas principais dos 5 schemas para auditar se a demonstração deixou lixo ou corrompeu dados. | Retorna exatamente `6` atividades, `4` execuções, `4` itens de mudas, `2` manifestações e `5` solicitações. Falar: *"A base terminou 100% intacta após todos os testes ao vivo."* |
| **4.5** | **Aba Notebook Validação (24 Testes):** clicar em **Run** na célula única | Executa automaticamente todos os 9 Testes Positivos (`TP-01` a `TP-09`) e 15 Testes Negativos (`TN-01` a `TN-15`) em subtransações revertidas, testando `GRANT`, `RLS`, `PK/FK/CHECK` e todas as 9 triggers. | Exibe a matriz real com **24 linhas**, todas marcadas como **`APROVADO`** (0 reprovados). Falar: *"Como resultado final da validação, temos 24 de 24 testes aprovados — 100% das regras de negócio e de segurança comprovadas diretamente dentro do PostgreSQL."* |

---

## PARTE 3 — ENCERRAMENTO NO SLIDE 14 (~1 min)

- **Slide 14 — Obrigado pela atenção! (Carlos — 1 min):** voltar para a aba dos slides no Slide 14 e sintetizar os **3 pilares entregues** — (1) modelagem completa de negócio (UML 2.5) e dados (4 DERs integrados em 5 schemas / 42 tabelas 3FN); (2) segurança comprovada diretamente no motor do SGBD (6 roles `NOBYPASSRLS`, 34 políticas `FORCE RLS`, 9 triggers e 5 views seguras); e (3) validação reproduzível com **24/24 testes aprovados (100%)** e contingência offline pronta — agradecendo e abrindo para perguntas.

---

## Respostas Rápidas para Perguntas Comuns da Banca

- **"Por que 5 schemas em 1 banco em vez de 4 bancos separados?"** -> Porque P06, P12, P14 e P16 compartilham entidades centrais (`atividade_manejo`, `lote_animal`, `unidade_produtiva`, `pessoa`). Bancos separados quebrariam chaves estrangeiras (FKs) e duplicariam dados.
- **"Por que vocês usaram `SET LOCAL ROLE` em vez de criar telas com Supabase Auth?"** -> O foco da disciplina é o motor relacional (SGBD). Como o SQL Editor roda como `postgres` (que tem `BYPASSRLS`), usar `ROLE` nativo com `NOBYPASSRLS` + `SET LOCAL ROLE` valida a segurança diretamente no PostgreSQL sem alterar `anon`/`authenticated`/`service_role`, e já deixa pronto para ligar `auth.uid()` no futuro.
- **"Por que Marina e Dra. Lívia não têm role no banco?"** -> Por requisito do projeto (`DD-G03`), fornecedora e veterinária externa atuam fora da aplicação; sua autoria é preservada em `core.pessoa`, separada do usuário interno que registra o documento.
- **"Qual versão do PostgreSQL está rodando?"** -> Os scripts são compatíveis com PostgreSQL 15+ (`security_invoker = true`), foram validados localmente em PostgreSQL 18.6 e estão hospedados em produção acadêmica no Supabase sobre **PostgreSQL 17.12**.

## Contingência Offline (se a internet cair)
1. Mostrar os **8 diagramas** (4 de negócio UML 2.5 + 4 DERs) diretamente de `diagramas/exportacoes/png/`.
2. Com PostgreSQL local, rodar os mesmos 14 blocos de `backup/contingencia_offline/sql/08_demonstracao.sql`.
3. Sem PostgreSQL local, exibir os logs reais em `evidencias/resultados/saida_06_consultas_manipulacao.txt` e `evidencias/resultados/saida_07_testes_validacao.txt`.
