# Evidencias de Testes Negativos (TN-01 a TN-15)

## Transparencia sobre o Ambiente de Execucao
- **Validacao executada:** Todos os 15 testes negativos (`TN-01` a `TN-15`) do script `sql/07_testes_validacao.sql` foram **efetivamente executados no PostgreSQL 18.6 local**, comprovando o bloqueio real de todas as violacoes de `GRANT`/`REVOKE`, `RLS`, `PK`, `FK`, `CHECK` e triggers de negocio, obtendo **15/15 APROVADOS**.
- **Log completo real:** consulte [saida_07_testes_validacao.txt](../resultados/saida_07_testes_validacao.txt).
- **Capturas de tela do painel Supabase (acao manual do estudante):** salve nesta pasta as capturas reais obtidas ao executar os blocos de erro (`08` a `13`) de `sql/08_demonstracao.sql` no SQL Editor do Supabase:
  - `TN01_operador_bloqueado_conferencia.png`
  - `TN02_gestor_bloqueado_validacao_orientacao.png`
  - `TN03_produtor_bloqueado_p14.png`
  - `TN05_produtor_rls_isolamento_up02.png`
  - `TN06_participacao_suspensa_tiago_rls.png`
  - `TN10_bloqueio_reabertura_e_cancelamento_p06.png`
  - `TN12_bloqueio_mudas_divergentes_e_saldo_p12.png`
  - `TN13_bloqueio_restricao_veterinaria_p14_p06.png`

## Resumo dos Resultados Reais Obtidos (PostgreSQL 18.6)

| ID | Modelo | Papel | Regra Testada | Comportamento Real Observado | Situacao |
| :---: | :---: | :--- | :--- | :--- | :---: |
| **TN-01** | P06 | `silvipro_operador` | `E03-P07` / `R049` | `permissao negada para tabela conferencia_execucao` | **APROVADO** |
| **TN-02** | core/P06 | `silvipro_gestor` | `E02-P17` | `permissao negada para tabela versao_orientacao` | **APROVADO** |
| **TN-03** | P14 | `silvipro_produtor` | `TR-06` | `permissao negada para esquema p14_veterinario` | **APROVADO** |
| **TN-04** | core | `silvipro_admin_org` | `E02-P17` | `permissao negada para tabela atividade_manejo` | **APROVADO** |
| **TN-05** | P16 | `silvipro_produtor` | `E02-P15` / RLS | `SELECT UP-02 = 0 linhas`; `INSERT` bloqueado por policy RLS | **APROVADO** |
| **TN-06** | P06 | `silvipro_operador` (susp.) | `E02-P28` / RLS | `0 linhas` visiveis para participacao suspensa (Tiago) | **APROVADO** |
| **TN-07** | P06 | `silvipro_tecnico` | `DN-G09` | `permissao negada para tabela conferencia_execucao` (DELETE) | **APROVADO** |
| **TN-08** | core | `postgres` | Integridade PK/FK | `unique_violation` (PK) e `foreign_key_violation` (FK) | **APROVADO** |
| **TN-09** | P12 | `postgres` | `DN-G07` (CHECK) | `check_violation` para `quantidade_declarada = -10` | **APROVADO** |
| **TN-10** | P06 | `postgres` (trigger) | `RN-P06-05` | Bloqueou reabertura de concluida e cancelamento em conferencia | **APROVADO** |
| **TN-11** | P06 | `silvipro_tecnico` | `DN-P06-08` | Bloqueou conclusao de `ATIV-02` sem parecer da RT Camila | **APROVADO** |
| **TN-12** | P12 | `silvipro_operador` | `RN-P12-02` / `DN-P12-04` | Bloqueou item divergente e excesso acima de 480 mudas | **APROVADO** |
| **TN-13** | P14/P06 | `silvipro_gestor` | `DN-P14-05` / `E08-P07` | Bloqueou liberacao de `ATIV-04` por restricao vigente no Lote B01 | **APROVADO** |
| **TN-14** | P14 | `postgres` (trigger) | `RN-P14-03` | Bloqueou alteracao silenciosa na manifestacao 1 do parecer | **APROVADO** |
| **TN-15** | P16 | `postgres` (trigger) | `DN-P16-01` / `DN-P16-04` | Bloqueou cancelamento pos-encaminhamento e ciclo `A -> B -> A` | **APROVADO** |
