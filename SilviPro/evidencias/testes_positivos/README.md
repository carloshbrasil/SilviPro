# Evidencias de Testes Positivos (TP-01 a TP-09)

## Transparencia sobre o Ambiente de Execucao
- **Validacao executada:** Todos os 9 testes positivos (`TP-01` a `TP-09`) do script `sql/07_testes_validacao.sql` foram **efetivamente executados no PostgreSQL 18.6 local** (simulando o ambiente Supabase com os mesmos 5 schemas, 6 roles `NOBYPASSRLS`, 35 politicas RLS e `SET LOCAL ROLE`), obtendo **9/9 APROVADOS**.
- **Log completo real:** consulte [saida_07_testes_validacao.txt](../resultados/saida_07_testes_validacao.txt).
- **Capturas de tela do painel Supabase (acao manual do estudante):** apos executar os scripts `sql/00` a `sql/07` no seu projeto Supabase em nuvem, salve nesta pasta as capturas de tela reais do SQL Editor com os nomes sugeridos:
  - `TP01_operador_consulta_rls_up01.png`
  - `TP02_operador_insere_execucao_ativ05.png`
  - `TP03_tecnico_conferencia_com_parecer_rt.png`
  - `TP04_operador_uso_mudas_dentro_saldo.png`
  - `TP05_rt_camila_decisao_substituicao_p12.png`
  - `TP06_tecnico_retificacao_parecer_p14.png`
  - `TP07_produtor_rafael_solicitacao_e_rls_p16.png`
  - `TP08_gestora_helena_decisao_encaminhamento_p16.png`
  - `TP09_admin_org_gestao_participacao.png`

## Resumo dos Resultados Reais Obtidos (PostgreSQL 18.6)

| ID | Modelo | Papel | Regra Validada | Resultado Obtido | Situacao |
| :---: | :---: | :--- | :--- | :--- | :---: |
| **TP-01** | P06 | `silvipro_operador` | `E03-P09` / RLS unidade | Retornou 5 atividades da UP-01 e 0 de outras unidades | **APROVADO** |
| **TP-02** | P06 | `silvipro_operador` | `RN-P06-01` | Insercao em `registro_execucao` concluida e revertida | **APROVADO** |
| **TP-03** | P06 | `silvipro_tecnico` | `DN-P06-08` | Conferencia concluida com parecer da RT Camila | **APROVADO** |
| **TP-04** | P12 | `silvipro_operador` | `DN-P12-04` | Uso de 100 mudas permitido (400 <= 480 conferidas) | **APROVADO** |
| **TP-05** | P12 | `silvipro_resp_tecnica` | `RN-P12-04` | Camila atualizou decisao de substituicao (1 linha) | **APROVADO** |
| **TP-06** | P14 | `silvipro_tecnico` | `RN-P14-03` | Emissao 3 encadeada preservando emissoes 1 e 2 | **APROVADO** |
| **TP-07** | P16 | `silvipro_produtor` | `E05-P05` / RLS | Rafael inseriu na UP-01; RLS retornou 5 da UP-01 e 0 da UP-02 | **APROVADO** |
| **TP-08** | P16 | `silvipro_gestor` | `R119` / `RN-P16-03` | Decisao institucional e encaminhamento registrados | **APROVADO** |
| **TP-09** | core | `silvipro_admin_org` | `E02-P10` | Admin atualizou participacao na propria organizacao IAPS | **APROVADO** |
