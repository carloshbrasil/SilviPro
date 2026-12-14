# Evidencias e Logs Reais de Execucao

Esta pasta armazena os resultados reais obtidos na validacao completa dos scripts SQL no PostgreSQL 18.6 (compativel com o ambiente gerenciado do Supabase):

- `saida_06_consultas_manipulacao.txt` — Saida real das 8 operacoes praticas de consulta, manipulacao DML, subconsultas, views e transacoes (`COMMIT`/`ROLLBACK`) de `sql/06_consultas_manipulacao.sql`.
- `saida_07_testes_validacao.txt` — Saida real da suite automatizada de 24 testes (`TP-01` a `TP-09` e `TN-01` a `TN-15`) de `sql/07_testes_validacao.sql`, com placar final **24 aprovados / 0 reprovados**.

## Capturas de Tela do Painel Supabase (Acao Manual)
Apos executar os scripts `sql/00` a `sql/07` no projeto Supabase em nuvem, salve nesta pasta as capturas reais:
- `supabase_schema_visualizer_core.png`
- `supabase_table_editor_atividades.png`
- `supabase_sql_editor_24_testes_aprovados.png`
