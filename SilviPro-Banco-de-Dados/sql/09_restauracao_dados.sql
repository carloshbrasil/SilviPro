-- ============================================================================
-- PROJETO ACADEMICO DE BANCO DE DADOS - SILVIPRO (P06, P12, P14 e P16)
-- Arquivo: sql/09_restauracao_dados.sql
-- Objetivo: Restaurar os dados ficticios ao estado inicial limpo apos testes
--           ou apresentacoes, permitindo repetir a demonstracao quantas vezes
--           forem necessarias.
-- Seguranca Supabase (Secao 16.2):
--   - NAO remove schemas, tabelas, funcoes, triggers, views, policies ou roles.
--   - NAO toca em nenhum objeto interno do Supabase (auth, storage, public, etc.).
--   - Limpa exclusivamente os dados das tabelas dos 5 schemas do SilviPro e
--     reinicia as sequencias IDENTITY.
--   - Apos executar este script, execute novamente o arquivo sql/05_insercao_dados.sql.
-- ============================================================================

BEGIN;

TRUNCATE TABLE
    -- Schema p16_solicitacoes
    p16_solicitacoes.providencia_protetiva_urgente,
    p16_solicitacoes.encaminhamento_atendimento,
    p16_solicitacoes.decisao_atendimento,
    p16_solicitacoes.triagem_atendimento,
    p16_solicitacoes.complemento_solicitacao,
    p16_solicitacoes.solicitacao_atendimento,
    -- Schema p14_veterinario
    p14_veterinario.incorporacao_parecer,
    p14_veterinario.restricao_veterinaria,
    p14_veterinario.parecer_solicitacao_vinculo,
    p14_veterinario.manifestacao_parecer,
    p14_veterinario.parecer_veterinario,
    p14_veterinario.solicitacao_parecer_alvo,
    p14_veterinario.solicitacao_parecer,
    -- Schema p12_mudas
    p12_mudas.uso_muda_atividade,
    p12_mudas.conferencia_recebimento,
    p12_mudas.item_entrega_documento,
    p12_mudas.item_entrega,
    p12_mudas.entrega_mudas,
    p12_mudas.registro_origem,
    p12_mudas.lote_mudas,
    p12_mudas.fornecedor,
    -- Schema p06_operacao
    p06_operacao.avaliacao_agronomica_atividade,
    p06_operacao.avaliacao_agronomica_posterior,
    p06_operacao.conferencia_execucao,
    p06_operacao.evidencia_execucao,
    p06_operacao.suspensao_atividade,
    p06_operacao.execucao_participante,
    p06_operacao.registro_execucao,
    p06_operacao.liberacao_atividade,
    -- Schema core
    core.documento_evidencia,
    core.visita_tecnica,
    core.ocorrencia_campo,
    core.atividade_manejo,
    core.versao_orientacao,
    core.lote_animal,
    core.area_manejo,
    core.participacao_unidade,
    core.participacao_organizacional,
    core.pessoa,
    core.vinculo_acompanhamento,
    core.unidade_produtiva,
    core.organizacao
RESTART IDENTITY CASCADE;

COMMIT;

-- Proximo passo obrigatorio:
-- Execute o script sql/05_insercao_dados.sql no SQL Editor do Supabase
-- para recarregar os registros ficticios iniciais em estado limpo.
