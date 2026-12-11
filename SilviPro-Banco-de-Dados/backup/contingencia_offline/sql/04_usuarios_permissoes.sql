-- ============================================================================
-- PROJETO ACADEMICO DE BANCO DE DADOS - SILVIPRO (P06, P12, P14 e P16)
-- Arquivo: sql/04_usuarios_permissoes.sql
-- Objetivo: Configuracao dos 6 papeis de negocio (CREATE ROLE), principio do
--           menor privilegio (REVOKE / GRANT em schemas, tabelas, colunas e
--           views) e politicas de Row Level Security (RLS + FORCE RLS).
-- Fundamentacao: E02-P08..P10, E02-P15, E02-P17, E03-P09, E05-P05, DD-G02, DD-G03.
--
-- SEGREGACAO SUPABASE (Secoes 10.4 e 10.5):
--   - Os papeis internos do Supabase (anon, authenticated, service_role) NAO
--     sao alterados nem removidos.
--   - Os 6 papeis de negocio sao criados com NOLOGIN e NOBYPASSRLS, garantindo
--     que nunca ignorem politicas RLS.
--   - Todos os papeis sao concedidos ao usuario atual (ex.: postgres no SQL
--     Editor) para permitir testes com SET LOCAL ROLE + variaveis de contexto
--     (app.current_pessoa_id e app.current_organizacao_id).
--   - Atores externos (Marina Lopes e Dra. Livia Moreira) NAO possuem role de
--     acesso direto ao banco (DD-G03, E06-P07, E08-P13).
-- ============================================================================

-- 1. Criacao idempotente dos 6 papeis nativos PostgreSQL (NOBYPASSRLS)
DO $$
DECLARE
    v_role TEXT;
    v_roles TEXT[] := ARRAY[
        'silvipro_gestor',
        'silvipro_tecnico',
        'silvipro_resp_tecnica',
        'silvipro_operador',
        'silvipro_produtor',
        'silvipro_admin_org'
    ];
BEGIN
    FOREACH v_role IN ARRAY v_roles LOOP
        IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = v_role) THEN
            EXECUTE format('CREATE ROLE %I NOLOGIN NOBYPASSRLS', v_role);
        END IF;
        -- Permite que o administrador da sessao (postgres no Supabase) alterne via SET LOCAL ROLE
        EXECUTE format('GRANT %I TO %I', v_role, current_user);
    END LOOP;
END;
$$;

-- ============================================================================
-- 2. FUNCOES AUXILIARES DE CONTEXTO PARA RLS (SECURITY DEFINER sem recursao)
-- ============================================================================

-- Retorna o pessoa_id da sessao atual (definido via SET LOCAL app.current_pessoa_id = '...')
CREATE OR REPLACE FUNCTION core.fn_pessoa_atual_id()
RETURNS BIGINT
LANGUAGE sql
STABLE
AS $$
    SELECT NULLIF(current_setting('app.current_pessoa_id', true), '')::BIGINT;
$$;

-- Retorna o organizacao_id da sessao atual (definido via SET LOCAL app.current_organizacao_id = '...')
CREATE OR REPLACE FUNCTION core.fn_organizacao_atual_id()
RETURNS BIGINT
LANGUAGE sql
STABLE
AS $$
    SELECT NULLIF(current_setting('app.current_organizacao_id', true), '')::BIGINT;
$$;

-- Verifica se a pessoa atual possui participacao ATIVA na organizacao informada (E02-P10, E02-P28)
CREATE OR REPLACE FUNCTION core.fn_participacao_ativa_na_org(p_org_id BIGINT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, core
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM core.participacao_organizacional po
        WHERE po.pessoa_id      = core.fn_pessoa_atual_id()
          AND po.organizacao_id = p_org_id
          AND po.status         = 'ativa'
          AND (po.data_fim IS NULL OR po.data_fim > CURRENT_DATE)
    );
$$;

-- Verifica se a pessoa atual tem acesso autorizado a unidade especifica na organizacao (E02-P15, E03-P09, E05-P05)
CREATE OR REPLACE FUNCTION core.fn_acesso_unidade_autorizado(p_org_id BIGINT, p_unidade_id BIGINT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, core
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM core.participacao_organizacional po
        JOIN core.participacao_unidade pu ON pu.participacao_id = po.participacao_id
        WHERE po.pessoa_id      = core.fn_pessoa_atual_id()
          AND po.organizacao_id = p_org_id
          AND pu.unidade_id     = p_unidade_id
          AND po.status         = 'ativa'
          AND (po.data_fim IS NULL OR po.data_fim > CURRENT_DATE)
          AND (pu.data_fim IS NULL OR pu.data_fim > CURRENT_DATE)
    );
$$;

-- Verifica se a pessoa atual tem participacao ativa em QUALQUER organizacao que acesse a unidade (para tabelas sem organizacao_id direta)
CREATE OR REPLACE FUNCTION core.fn_acesso_unidade_qualquer_org(p_unidade_id BIGINT)
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = pg_catalog, core
AS $$
    SELECT EXISTS (
        SELECT 1
        FROM core.participacao_organizacional po
        JOIN core.participacao_unidade pu ON pu.participacao_id = po.participacao_id
        WHERE po.pessoa_id      = core.fn_pessoa_atual_id()
          AND po.organizacao_id = core.fn_organizacao_atual_id()
          AND pu.unidade_id     = p_unidade_id
          AND po.status         = 'ativa'
          AND (po.data_fim IS NULL OR po.data_fim > CURRENT_DATE)
          AND (pu.data_fim IS NULL OR pu.data_fim > CURRENT_DATE)
    );
$$;

-- ============================================================================
-- 3. REVOGACAO GLOBAL DE PUBLIC (Menor Privilegio)
-- ============================================================================
REVOKE ALL ON ALL TABLES    IN SCHEMA core, p06_operacao, p12_mudas, p14_veterinario, p16_solicitacoes FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA core, p06_operacao, p12_mudas, p14_veterinario, p16_solicitacoes FROM PUBLIC;

-- Execucao das funcoes auxiliares de contexto para os 6 papeis
GRANT EXECUTE ON FUNCTION core.fn_pessoa_atual_id()                     TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor, silvipro_admin_org;
GRANT EXECUTE ON FUNCTION core.fn_organizacao_atual_id()                TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor, silvipro_admin_org;
GRANT EXECUTE ON FUNCTION core.fn_participacao_ativa_na_org(BIGINT)     TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor, silvipro_admin_org;
GRANT EXECUTE ON FUNCTION core.fn_acesso_unidade_autorizado(BIGINT, BIGINT) TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor, silvipro_admin_org;
GRANT EXECUTE ON FUNCTION core.fn_acesso_unidade_qualquer_org(BIGINT)   TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor, silvipro_admin_org;

-- ============================================================================
-- 4. CONCESSAO DE PERMISSOES POR PAPEL (Schemas, Tabelas, Colunas e Views)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 4.1 PAPEL: silvipro_gestor (Helena Duarte)
-- Pode: liberar/cancelar atividades (P06), consultar P12/P14, decidir/priorizar
--       solicitacoes (P16), gerenciar vinculos.
-- NAO pode: validar orientacao tecnica (Camila), conferir execucao (Marcelo),
--           aprovar substituicao tecnica de mudas (Camila), excluir historico.
-- ----------------------------------------------------------------------------
GRANT USAGE ON SCHEMA core, p06_operacao, p12_mudas, p14_veterinario, p16_solicitacoes TO silvipro_gestor;
GRANT SELECT ON ALL TABLES IN SCHEMA core, p06_operacao, p12_mudas, p14_veterinario, p16_solicitacoes TO silvipro_gestor;

-- Escrita permitida ao gestor
GRANT INSERT, UPDATE ON core.vinculo_acompanhamento TO silvipro_gestor;
GRANT UPDATE (status, motivo_cancelamento, cancelado_por_id, cancelado_em, responsavel_principal_id, prazo_previsto)
    ON core.atividade_manejo TO silvipro_gestor;
GRANT INSERT ON p06_operacao.liberacao_atividade TO silvipro_gestor;
GRANT INSERT ON p06_operacao.suspensao_atividade TO silvipro_gestor;
GRANT UPDATE (prioridade_atribuida, status, solicitacao_referencia_id, motivo_encerramento)
    ON p16_solicitacoes.solicitacao_atendimento TO silvipro_gestor;
GRANT INSERT ON p16_solicitacoes.decisao_atendimento TO silvipro_gestor;
GRANT INSERT ON p16_solicitacoes.encaminhamento_atendimento TO silvipro_gestor;
GRANT INSERT ON p16_solicitacoes.providencia_protetiva_urgente TO silvipro_gestor;
GRANT INSERT ON core.documento_evidencia TO silvipro_gestor;

GRANT USAGE, SELECT ON SEQUENCE
    core.vinculo_acompanhamento_vinculo_id_seq,
    core.documento_evidencia_evidencia_id_seq,
    p06_operacao.liberacao_atividade_liberacao_id_seq,
    p06_operacao.suspensao_atividade_suspensao_id_seq,
    p16_solicitacoes.decisao_atendimento_decisao_id_seq,
    p16_solicitacoes.encaminhamento_atendimento_encaminhamento_id_seq,
    p16_solicitacoes.providencia_protetiva_urgente_providencia_id_seq
TO silvipro_gestor;

-- ----------------------------------------------------------------------------
-- 4.2 PAPEL: silvipro_tecnico (Marcelo Costa)
-- Pode: conferir execucoes e registrar avaliacoes agronomicas (P06), conferir
--       mudas e abrir ocorrencias (P12), solicitar/registrar pareceres e
--       restricoes veterinarias (P14), realizar triagem e complementos (P16).
-- NAO pode: liberar atividade sozinho (Helena), validar/retirar orientacao (Camila),
--           tomar decisao institucional em P16 (Helena), gerenciar contas (Admin).
-- ----------------------------------------------------------------------------
GRANT USAGE ON SCHEMA core, p06_operacao, p12_mudas, p14_veterinario, p16_solicitacoes TO silvipro_tecnico;
GRANT SELECT ON ALL TABLES IN SCHEMA core, p06_operacao, p12_mudas, p14_veterinario, p16_solicitacoes TO silvipro_tecnico;

GRANT INSERT ON core.ocorrencia_campo, core.visita_tecnica, core.documento_evidencia TO silvipro_tecnico;
GRANT UPDATE (status, concluida_em) ON core.atividade_manejo TO silvipro_tecnico;
GRANT UPDATE (status, responsavel_analise_id) ON core.ocorrencia_campo TO silvipro_tecnico;

-- P06
GRANT INSERT ON p06_operacao.conferencia_execucao, p06_operacao.suspensao_atividade,
                p06_operacao.avaliacao_agronomica_posterior, p06_operacao.avaliacao_agronomica_atividade TO silvipro_tecnico;
-- P12
GRANT INSERT ON p12_mudas.fornecedor, p12_mudas.lote_mudas, p12_mudas.registro_origem,
                p12_mudas.entrega_mudas, p12_mudas.item_entrega, p12_mudas.item_entrega_documento,
                p12_mudas.conferencia_recebimento, p12_mudas.uso_muda_atividade TO silvipro_tecnico;
GRANT UPDATE (quantidade_conferida_disponivel, situacao_conferencia, lacunas_identificadas)
    ON p12_mudas.item_entrega TO silvipro_tecnico;
-- P14
GRANT INSERT ON p14_veterinario.solicitacao_parecer, p14_veterinario.solicitacao_parecer_alvo,
                p14_veterinario.parecer_veterinario, p14_veterinario.manifestacao_parecer,
                p14_veterinario.parecer_solicitacao_vinculo, p14_veterinario.restricao_veterinaria,
                p14_veterinario.incorporacao_parecer TO silvipro_tecnico;
GRANT UPDATE (status) ON p14_veterinario.solicitacao_parecer TO silvipro_tecnico;
GRANT UPDATE (vigente) ON p14_veterinario.manifestacao_parecer TO silvipro_tecnico;
GRANT UPDATE (status, data_cessacao, fundamento_cessacao, confirmado_por_profissional_id, registrador_cessacao_id)
    ON p14_veterinario.restricao_veterinaria TO silvipro_tecnico;
-- P16
GRANT INSERT ON p16_solicitacoes.triagem_atendimento, p16_solicitacoes.complemento_solicitacao,
                p16_solicitacoes.encaminhamento_atendimento, p16_solicitacoes.providencia_protetiva_urgente TO silvipro_tecnico;
GRANT UPDATE (status) ON p16_solicitacoes.solicitacao_atendimento TO silvipro_tecnico;
GRANT UPDATE (vigente, lacunas_identificadas, indicacao_duplicidade_id) ON p16_solicitacoes.triagem_atendimento TO silvipro_tecnico;

GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA p06_operacao, p12_mudas, p14_veterinario, p16_solicitacoes TO silvipro_tecnico;
GRANT USAGE, SELECT ON SEQUENCE
    core.ocorrencia_campo_ocorrencia_id_seq,
    core.visita_tecnica_visita_id_seq,
    core.documento_evidencia_evidencia_id_seq
TO silvipro_tecnico;

-- ----------------------------------------------------------------------------
-- 4.3 PAPEL: silvipro_resp_tecnica (Eng. Camila Nunes)
-- Pode: validar/devolver/rejeitar/retirar versao_orientacao (P04), registrar
--       parecer tecnico em conferencia apos retirada (P06), decidir substituicao
--       tecnica de mudas (P12), incorporar parecer veterinario (P14), registrar
--       parecer tecnico em triagem (P16).
-- NAO pode: liberar recursos operacionais (Helena), gerenciar contas (Admin).
-- ----------------------------------------------------------------------------
GRANT USAGE ON SCHEMA core, p06_operacao, p12_mudas, p14_veterinario, p16_solicitacoes TO silvipro_resp_tecnica;
GRANT SELECT ON ALL TABLES IN SCHEMA core, p06_operacao, p12_mudas, p14_veterinario, p16_solicitacoes TO silvipro_resp_tecnica;

GRANT UPDATE (status, validador_participacao_id, data_decisao, motivo_decisao)
    ON core.versao_orientacao TO silvipro_resp_tecnica;
GRANT UPDATE (parecer_rt_participacao_id, parecer_rt_texto)
    ON p06_operacao.conferencia_execucao TO silvipro_resp_tecnica;
GRANT INSERT ON p06_operacao.conferencia_execucao TO silvipro_resp_tecnica;
GRANT UPDATE (decisao_rt_substituicao, rt_participacao_id, parecer_rt)
    ON p12_mudas.conferencia_recebimento TO silvipro_resp_tecnica;
GRANT UPDATE (situacao_conferencia) ON p12_mudas.item_entrega TO silvipro_resp_tecnica;
GRANT INSERT ON p14_veterinario.incorporacao_parecer TO silvipro_resp_tecnica;
GRANT UPDATE (parecer_rt_participacao_id, parecer_rt_texto)
    ON p16_solicitacoes.triagem_atendimento TO silvipro_resp_tecnica;

GRANT USAGE, SELECT ON SEQUENCE
    p06_operacao.conferencia_execucao_conferencia_id_seq,
    p14_veterinario.incorporacao_parecer_incorporacao_id_seq
TO silvipro_resp_tecnica;

-- ----------------------------------------------------------------------------
-- 4.4 PAPEL: silvipro_operador (Joao Batista Ferreira)
-- Pode: consultar atividades atribuidas nas unidades autorizadas, registrar
--       execucao, participantes, evidencias, suspensoes e ocorrencias (P06),
--       registrar chegada e itens de mudas e uso em campo (P12).
-- NAO pode: liberar atividades, conferir proprio servico, cancelar atividade,
--           alterar orientacoes, acessar P14 ou decidir P16.
-- ----------------------------------------------------------------------------
GRANT USAGE ON SCHEMA core, p06_operacao, p12_mudas TO silvipro_operador;

GRANT SELECT ON core.organizacao, core.unidade_produtiva, core.vinculo_acompanhamento,
                core.pessoa, core.participacao_organizacional, core.participacao_unidade,
                core.area_manejo, core.lote_animal, core.versao_orientacao,
                core.atividade_manejo, core.ocorrencia_campo, core.documento_evidencia
TO silvipro_operador;

GRANT SELECT ON p06_operacao.liberacao_atividade, p06_operacao.registro_execucao,
                p06_operacao.execucao_participante, p06_operacao.suspensao_atividade,
                p06_operacao.evidencia_execucao, p06_operacao.conferencia_execucao,
                p06_operacao.vw_atividades_execucao_conferencia
TO silvipro_operador;

GRANT SELECT ON p12_mudas.fornecedor, p12_mudas.lote_mudas, p12_mudas.registro_origem,
                p12_mudas.entrega_mudas, p12_mudas.item_entrega, p12_mudas.item_entrega_documento,
                p12_mudas.conferencia_recebimento, p12_mudas.uso_muda_atividade,
                p12_mudas.vw_saldo_uso_mudas_conferidas
TO silvipro_operador;

-- Escrita permitida ao operador
GRANT UPDATE (status) ON core.atividade_manejo TO silvipro_operador;
GRANT INSERT ON core.ocorrencia_campo, core.documento_evidencia TO silvipro_operador;
GRANT INSERT, UPDATE (fim_real, termino_informado, data_termino_informado, descricao_realizado, quantidade_realizada, unidade_medida)
    ON p06_operacao.registro_execucao TO silvipro_operador;
GRANT INSERT ON p06_operacao.execucao_participante, p06_operacao.suspensao_atividade, p06_operacao.evidencia_execucao TO silvipro_operador;
GRANT INSERT ON p12_mudas.entrega_mudas, p12_mudas.item_entrega, p12_mudas.item_entrega_documento,
                p12_mudas.registro_origem, p12_mudas.uso_muda_atividade TO silvipro_operador;

GRANT USAGE, SELECT ON SEQUENCE
    core.ocorrencia_campo_ocorrencia_id_seq,
    core.documento_evidencia_evidencia_id_seq,
    p06_operacao.registro_execucao_registro_execucao_id_seq,
    p06_operacao.suspensao_atividade_suspensao_id_seq,
    p12_mudas.entrega_mudas_entrega_id_seq,
    p12_mudas.item_entrega_item_entrega_id_seq,
    p12_mudas.registro_origem_registro_origem_id_seq,
    p12_mudas.uso_muda_atividade_uso_muda_id_seq
TO silvipro_operador;

-- ----------------------------------------------------------------------------
-- 4.5 PAPEL: silvipro_produtor (Rafael Souza)
-- Pode: consultar dados da PROPRIA unidade (RLS), abrir solicitacoes de
--       atendimento, responder complementos e cancelar solicitacao antes do
--       encaminhamento (P16).
-- NAO pode: consultar outra propriedade (RLS), alterar medicoes/conferencias,
--           alterar atividades/orientacoes ou manipular P14 (E05-P05, E05-P10).
-- ----------------------------------------------------------------------------
GRANT USAGE ON SCHEMA core, p06_operacao, p12_mudas, p16_solicitacoes TO silvipro_produtor;

GRANT SELECT ON core.organizacao, core.unidade_produtiva, core.vinculo_acompanhamento,
                core.area_manejo, core.lote_animal, core.versao_orientacao,
                core.atividade_manejo, core.ocorrencia_campo, core.visita_tecnica,
                core.documento_evidencia, core.vw_resumo_unidades_vinculos
TO silvipro_produtor;

-- Minimizacao de dados pessoais (E05-P07): produtor consulta apenas identificacao basica de pessoas
GRANT SELECT (pessoa_id, nome_completo, natureza) ON core.pessoa TO silvipro_produtor;

GRANT SELECT ON p06_operacao.conferencia_execucao, p06_operacao.avaliacao_agronomica_posterior,
                p06_operacao.vw_atividades_execucao_conferencia
TO silvipro_produtor;

GRANT SELECT ON p12_mudas.entrega_mudas, p12_mudas.item_entrega, p12_mudas.vw_saldo_uso_mudas_conferidas
TO silvipro_produtor;

GRANT SELECT ON p16_solicitacoes.solicitacao_atendimento, p16_solicitacoes.complemento_solicitacao,
                p16_solicitacoes.decisao_atendimento, p16_solicitacoes.encaminhamento_atendimento,
                p16_solicitacoes.vw_painel_triagem_encaminhamentos
TO silvipro_produtor;

-- Escrita estritamente limitada ao papel do produtor em P16
GRANT INSERT ON p16_solicitacoes.solicitacao_atendimento TO silvipro_produtor;
GRANT UPDATE (status, motivo_encerramento) ON p16_solicitacoes.solicitacao_atendimento TO silvipro_produtor;
GRANT INSERT ON p16_solicitacoes.complemento_solicitacao TO silvipro_produtor;
GRANT INSERT ON core.documento_evidencia TO silvipro_produtor;

GRANT USAGE, SELECT ON SEQUENCE
    p16_solicitacoes.solicitacao_atendimento_solicitacao_id_seq,
    p16_solicitacoes.complemento_solicitacao_complemento_id_seq,
    core.documento_evidencia_evidencia_id_seq
TO silvipro_produtor;

-- ----------------------------------------------------------------------------
-- 4.6 PAPEL: silvipro_admin_org (Apoio Administrativo)
-- Pode: consultar organizacao/unidades e gerenciar participacoes e escopos de
--       unidades da PROPRIA organizacao (E02-P08, E02-P10).
-- NAO pode: inserir, editar ou excluir NENHUM conteudo tecnico (P06, P12, P14,
--           P16, versao_orientacao, atividade_manejo) (E02-P09, E02-P17).
-- ----------------------------------------------------------------------------
GRANT USAGE ON SCHEMA core TO silvipro_admin_org;

GRANT SELECT ON core.organizacao, core.unidade_produtiva, core.vinculo_acompanhamento,
                core.pessoa, core.participacao_organizacional, core.participacao_unidade
TO silvipro_admin_org;

GRANT INSERT, UPDATE ON core.pessoa, core.participacao_organizacional, core.participacao_unidade TO silvipro_admin_org;

GRANT USAGE, SELECT ON SEQUENCE
    core.pessoa_pessoa_id_seq,
    core.participacao_organizacional_participacao_id_seq,
    core.participacao_unidade_participacao_unidade_id_seq
TO silvipro_admin_org;

-- ============================================================================
-- 5. ROW LEVEL SECURITY (RLS) - ISOLAMENTO POR ORGANIZACAO, UNIDADE E STATUS
-- Fundamentacao: E02-P10, E02-P15, E02-P28, E03-P09, E05-P05, DN-G03.
-- ============================================================================

-- Habilitar e forcar RLS em todas as tabelas com escopo organizacional ou de unidade
ALTER TABLE core.unidade_produtiva                    ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.unidade_produtiva                    FORCE  ROW LEVEL SECURITY;
ALTER TABLE core.vinculo_acompanhamento               ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.vinculo_acompanhamento               FORCE  ROW LEVEL SECURITY;
ALTER TABLE core.participacao_organizacional          ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.participacao_organizacional          FORCE  ROW LEVEL SECURITY;
ALTER TABLE core.participacao_unidade                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.participacao_unidade                 FORCE  ROW LEVEL SECURITY;
ALTER TABLE core.area_manejo                          ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.area_manejo                          FORCE  ROW LEVEL SECURITY;
ALTER TABLE core.lote_animal                          ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.lote_animal                          FORCE  ROW LEVEL SECURITY;
ALTER TABLE core.versao_orientacao                    ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.versao_orientacao                    FORCE  ROW LEVEL SECURITY;
ALTER TABLE core.atividade_manejo                     ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.atividade_manejo                     FORCE  ROW LEVEL SECURITY;
ALTER TABLE core.ocorrencia_campo                     ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.ocorrencia_campo                     FORCE  ROW LEVEL SECURITY;
ALTER TABLE core.visita_tecnica                       ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.visita_tecnica                       FORCE  ROW LEVEL SECURITY;
ALTER TABLE core.documento_evidencia                  ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.documento_evidencia                  FORCE  ROW LEVEL SECURITY;

ALTER TABLE p06_operacao.liberacao_atividade          ENABLE ROW LEVEL SECURITY;
ALTER TABLE p06_operacao.liberacao_atividade          FORCE  ROW LEVEL SECURITY;
ALTER TABLE p06_operacao.registro_execucao            ENABLE ROW LEVEL SECURITY;
ALTER TABLE p06_operacao.registro_execucao            FORCE  ROW LEVEL SECURITY;
ALTER TABLE p06_operacao.suspensao_atividade          ENABLE ROW LEVEL SECURITY;
ALTER TABLE p06_operacao.suspensao_atividade          FORCE  ROW LEVEL SECURITY;
ALTER TABLE p06_operacao.conferencia_execucao         ENABLE ROW LEVEL SECURITY;
ALTER TABLE p06_operacao.conferencia_execucao         FORCE  ROW LEVEL SECURITY;
ALTER TABLE p06_operacao.avaliacao_agronomica_posterior ENABLE ROW LEVEL SECURITY;
ALTER TABLE p06_operacao.avaliacao_agronomica_posterior FORCE  ROW LEVEL SECURITY;

ALTER TABLE p12_mudas.fornecedor                      ENABLE ROW LEVEL SECURITY;
ALTER TABLE p12_mudas.fornecedor                      FORCE  ROW LEVEL SECURITY;
ALTER TABLE p12_mudas.entrega_mudas                   ENABLE ROW LEVEL SECURITY;
ALTER TABLE p12_mudas.entrega_mudas                   FORCE  ROW LEVEL SECURITY;
ALTER TABLE p12_mudas.item_entrega                    ENABLE ROW LEVEL SECURITY;
ALTER TABLE p12_mudas.item_entrega                    FORCE  ROW LEVEL SECURITY;
ALTER TABLE p12_mudas.conferencia_recebimento         ENABLE ROW LEVEL SECURITY;
ALTER TABLE p12_mudas.conferencia_recebimento         FORCE  ROW LEVEL SECURITY;
ALTER TABLE p12_mudas.uso_muda_atividade              ENABLE ROW LEVEL SECURITY;
ALTER TABLE p12_mudas.uso_muda_atividade              FORCE  ROW LEVEL SECURITY;

ALTER TABLE p14_veterinario.solicitacao_parecer       ENABLE ROW LEVEL SECURITY;
ALTER TABLE p14_veterinario.solicitacao_parecer       FORCE  ROW LEVEL SECURITY;
ALTER TABLE p14_veterinario.parecer_veterinario       ENABLE ROW LEVEL SECURITY;
ALTER TABLE p14_veterinario.parecer_veterinario       FORCE  ROW LEVEL SECURITY;
ALTER TABLE p14_veterinario.manifestacao_parecer      ENABLE ROW LEVEL SECURITY;
ALTER TABLE p14_veterinario.manifestacao_parecer      FORCE  ROW LEVEL SECURITY;
ALTER TABLE p14_veterinario.restricao_veterinaria     ENABLE ROW LEVEL SECURITY;
ALTER TABLE p14_veterinario.restricao_veterinaria     FORCE  ROW LEVEL SECURITY;
ALTER TABLE p14_veterinario.incorporacao_parecer      ENABLE ROW LEVEL SECURITY;
ALTER TABLE p14_veterinario.incorporacao_parecer      FORCE  ROW LEVEL SECURITY;

ALTER TABLE p16_solicitacoes.solicitacao_atendimento  ENABLE ROW LEVEL SECURITY;
ALTER TABLE p16_solicitacoes.solicitacao_atendimento  FORCE  ROW LEVEL SECURITY;
ALTER TABLE p16_solicitacoes.complemento_solicitacao  ENABLE ROW LEVEL SECURITY;
ALTER TABLE p16_solicitacoes.complemento_solicitacao  FORCE  ROW LEVEL SECURITY;
ALTER TABLE p16_solicitacoes.triagem_atendimento      ENABLE ROW LEVEL SECURITY;
ALTER TABLE p16_solicitacoes.triagem_atendimento      FORCE  ROW LEVEL SECURITY;
ALTER TABLE p16_solicitacoes.decisao_atendimento      ENABLE ROW LEVEL SECURITY;
ALTER TABLE p16_solicitacoes.decisao_atendimento      FORCE  ROW LEVEL SECURITY;
ALTER TABLE p16_solicitacoes.encaminhamento_atendimento ENABLE ROW LEVEL SECURITY;
ALTER TABLE p16_solicitacoes.encaminhamento_atendimento FORCE  ROW LEVEL SECURITY;
ALTER TABLE p16_solicitacoes.providencia_protetiva_urgente ENABLE ROW LEVEL SECURITY;
ALTER TABLE p16_solicitacoes.providencia_protetiva_urgente FORCE  ROW LEVEL SECURITY;

-- ----------------------------------------------------------------------------
-- Politicas RLS - Schema core
-- ----------------------------------------------------------------------------

-- unidade_produtiva: visivel apenas para unidades autorizadas da pessoa ativa (ou admin da org)
CREATE POLICY pol_unidade_acesso ON core.unidade_produtiva
    FOR SELECT
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor
    USING (core.fn_acesso_unidade_qualquer_org(unidade_id));

CREATE POLICY pol_unidade_admin_org ON core.unidade_produtiva
    FOR SELECT
    TO silvipro_admin_org
    USING (
        EXISTS (
            SELECT 1 FROM core.vinculo_acompanhamento v
            WHERE v.unidade_id = unidade_produtiva.unidade_id
              AND v.organizacao_id = core.fn_organizacao_atual_id()
              AND core.fn_participacao_ativa_na_org(v.organizacao_id)
        )
    );

-- vinculo_acompanhamento: isolado por organizacao e unidade autorizada (ou org para admin)
CREATE POLICY pol_vinculo_unidade ON core.vinculo_acompanhamento
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor
    USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id))
    WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));

CREATE POLICY pol_vinculo_admin ON core.vinculo_acompanhamento
    FOR SELECT
    TO silvipro_admin_org
    USING (organizacao_id = core.fn_organizacao_atual_id() AND core.fn_participacao_ativa_na_org(organizacao_id));

-- participacao_organizacional: isolada por organizacao (E02-P10: admin nao concede acesso fora de sua org)
CREATE POLICY pol_part_org_isolamento ON core.participacao_organizacional
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_admin_org
    USING (organizacao_id = core.fn_organizacao_atual_id() AND core.fn_participacao_ativa_na_org(organizacao_id))
    WITH CHECK (organizacao_id = core.fn_organizacao_atual_id() AND core.fn_participacao_ativa_na_org(organizacao_id));

-- participacao_unidade: isolada por organizacao da participacao vinculada
CREATE POLICY pol_part_uni_isolamento ON core.participacao_unidade
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_admin_org
    USING (
        EXISTS (
            SELECT 1 FROM core.participacao_organizacional po
            WHERE po.participacao_id = participacao_unidade.participacao_id
              AND po.organizacao_id  = core.fn_organizacao_atual_id()
              AND core.fn_participacao_ativa_na_org(po.organizacao_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM core.participacao_organizacional po
            WHERE po.participacao_id = participacao_unidade.participacao_id
              AND po.organizacao_id  = core.fn_organizacao_atual_id()
              AND core.fn_participacao_ativa_na_org(po.organizacao_id)
        )
    );

-- area_manejo
CREATE POLICY pol_area_unidade ON core.area_manejo
    FOR SELECT
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor
    USING (core.fn_acesso_unidade_qualquer_org(unidade_id));

-- lote_animal
CREATE POLICY pol_lote_unidade ON core.lote_animal
    FOR SELECT
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor
    USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));

-- versao_orientacao
CREATE POLICY pol_versao_ori_unidade ON core.versao_orientacao
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor
    USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id))
    WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));

-- atividade_manejo
CREATE POLICY pol_atividade_unidade ON core.atividade_manejo
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor
    USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id))
    WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));

-- ocorrencia_campo
CREATE POLICY pol_ocorrencia_unidade ON core.ocorrencia_campo
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor
    USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id))
    WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));

-- visita_tecnica
CREATE POLICY pol_visita_unidade ON core.visita_tecnica
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_produtor
    USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id))
    WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));

-- documento_evidencia
CREATE POLICY pol_evidencia_unidade ON core.documento_evidencia
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor
    USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id))
    WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));

-- ----------------------------------------------------------------------------
-- Politicas RLS - Schema p06_operacao
-- ----------------------------------------------------------------------------
CREATE POLICY pol_p06_liberacao ON p06_operacao.liberacao_atividade
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador
    USING (
        EXISTS (
            SELECT 1 FROM core.atividade_manejo a
            WHERE a.atividade_id = liberacao_atividade.atividade_id
              AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM core.atividade_manejo a
            WHERE a.atividade_id = liberacao_atividade.atividade_id
              AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)
        )
    );

CREATE POLICY pol_p06_execucao ON p06_operacao.registro_execucao
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador
    USING (
        EXISTS (
            SELECT 1 FROM core.atividade_manejo a
            WHERE a.atividade_id = registro_execucao.atividade_id
              AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM core.atividade_manejo a
            WHERE a.atividade_id = registro_execucao.atividade_id
              AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)
        )
    );

CREATE POLICY pol_p06_suspensao ON p06_operacao.suspensao_atividade
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador
    USING (
        EXISTS (
            SELECT 1 FROM core.atividade_manejo a
            WHERE a.atividade_id = suspensao_atividade.atividade_id
              AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM core.atividade_manejo a
            WHERE a.atividade_id = suspensao_atividade.atividade_id
              AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)
        )
    );

CREATE POLICY pol_p06_conferencia ON p06_operacao.conferencia_execucao
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor
    USING (
        EXISTS (
            SELECT 1 FROM core.atividade_manejo a
            WHERE a.atividade_id = conferencia_execucao.atividade_id
              AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM core.atividade_manejo a
            WHERE a.atividade_id = conferencia_execucao.atividade_id
              AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)
        )
    );

CREATE POLICY pol_p06_avaliacao ON p06_operacao.avaliacao_agronomica_posterior
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_produtor
    USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id))
    WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));

-- ----------------------------------------------------------------------------
-- Politicas RLS - Schema p12_mudas
-- ----------------------------------------------------------------------------
CREATE POLICY pol_p12_fornecedor ON p12_mudas.fornecedor
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador
    USING (organizacao_id = core.fn_organizacao_atual_id() AND core.fn_participacao_ativa_na_org(organizacao_id))
    WITH CHECK (organizacao_id = core.fn_organizacao_atual_id() AND core.fn_participacao_ativa_na_org(organizacao_id));

CREATE POLICY pol_p12_entrega ON p12_mudas.entrega_mudas
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor
    USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id))
    WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));

CREATE POLICY pol_p12_item ON p12_mudas.item_entrega
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor
    USING (
        EXISTS (
            SELECT 1 FROM p12_mudas.entrega_mudas e
            WHERE e.entrega_id = item_entrega.entrega_id
              AND core.fn_acesso_unidade_autorizado(e.organizacao_id, e.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM p12_mudas.entrega_mudas e
            WHERE e.entrega_id = item_entrega.entrega_id
              AND core.fn_acesso_unidade_autorizado(e.organizacao_id, e.unidade_id)
        )
    );

CREATE POLICY pol_p12_conferencia ON p12_mudas.conferencia_recebimento
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador
    USING (
        EXISTS (
            SELECT 1 FROM p12_mudas.entrega_mudas e
            WHERE e.entrega_id = conferencia_recebimento.entrega_id
              AND core.fn_acesso_unidade_autorizado(e.organizacao_id, e.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM p12_mudas.entrega_mudas e
            WHERE e.entrega_id = conferencia_recebimento.entrega_id
              AND core.fn_acesso_unidade_autorizado(e.organizacao_id, e.unidade_id)
        )
    );

CREATE POLICY pol_p12_uso ON p12_mudas.uso_muda_atividade
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador
    USING (
        EXISTS (
            SELECT 1 FROM core.atividade_manejo a
            WHERE a.atividade_id = uso_muda_atividade.atividade_id
              AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM core.atividade_manejo a
            WHERE a.atividade_id = uso_muda_atividade.atividade_id
              AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)
        )
    );

-- ----------------------------------------------------------------------------
-- Politicas RLS - Schema p14_veterinario
-- ----------------------------------------------------------------------------
CREATE POLICY pol_p14_solicitacao ON p14_veterinario.solicitacao_parecer
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica
    USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id))
    WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));

CREATE POLICY pol_p14_parecer ON p14_veterinario.parecer_veterinario
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica
    USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id))
    WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));

CREATE POLICY pol_p14_manifestacao ON p14_veterinario.manifestacao_parecer
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica
    USING (
        EXISTS (
            SELECT 1 FROM p14_veterinario.parecer_veterinario pv
            WHERE pv.parecer_id = manifestacao_parecer.parecer_id
              AND core.fn_acesso_unidade_autorizado(pv.organizacao_id, pv.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM p14_veterinario.parecer_veterinario pv
            WHERE pv.parecer_id = manifestacao_parecer.parecer_id
              AND core.fn_acesso_unidade_autorizado(pv.organizacao_id, pv.unidade_id)
        )
    );

CREATE POLICY pol_p14_restricao ON p14_veterinario.restricao_veterinaria
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica
    USING (
        EXISTS (
            SELECT 1 FROM core.lote_animal la
            WHERE la.lote_animal_id = restricao_veterinaria.lote_animal_id
              AND core.fn_acesso_unidade_autorizado(la.organizacao_id, la.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM core.lote_animal la
            WHERE la.lote_animal_id = restricao_veterinaria.lote_animal_id
              AND core.fn_acesso_unidade_autorizado(la.organizacao_id, la.unidade_id)
        )
    );

CREATE POLICY pol_p14_incorporacao ON p14_veterinario.incorporacao_parecer
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica
    USING (
        EXISTS (
            SELECT 1 FROM p14_veterinario.manifestacao_parecer mp
            JOIN p14_veterinario.parecer_veterinario pv ON pv.parecer_id = mp.parecer_id
            WHERE mp.manifestacao_id = incorporacao_parecer.manifestacao_id
              AND core.fn_acesso_unidade_autorizado(pv.organizacao_id, pv.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM p14_veterinario.manifestacao_parecer mp
            JOIN p14_veterinario.parecer_veterinario pv ON pv.parecer_id = mp.parecer_id
            WHERE mp.manifestacao_id = incorporacao_parecer.manifestacao_id
              AND core.fn_acesso_unidade_autorizado(pv.organizacao_id, pv.unidade_id)
        )
    );

-- ----------------------------------------------------------------------------
-- Politicas RLS - Schema p16_solicitacoes
-- ----------------------------------------------------------------------------
CREATE POLICY pol_p16_solicitacao ON p16_solicitacoes.solicitacao_atendimento
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_produtor
    USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id))
    WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));

CREATE POLICY pol_p16_complemento ON p16_solicitacoes.complemento_solicitacao
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_produtor
    USING (
        EXISTS (
            SELECT 1 FROM p16_solicitacoes.solicitacao_atendimento s
            WHERE s.solicitacao_id = complemento_solicitacao.solicitacao_id
              AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM p16_solicitacoes.solicitacao_atendimento s
            WHERE s.solicitacao_id = complemento_solicitacao.solicitacao_id
              AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)
        )
    );

CREATE POLICY pol_p16_triagem ON p16_solicitacoes.triagem_atendimento
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica
    USING (
        EXISTS (
            SELECT 1 FROM p16_solicitacoes.solicitacao_atendimento s
            WHERE s.solicitacao_id = triagem_atendimento.solicitacao_id
              AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM p16_solicitacoes.solicitacao_atendimento s
            WHERE s.solicitacao_id = triagem_atendimento.solicitacao_id
              AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)
        )
    );

CREATE POLICY pol_p16_decisao ON p16_solicitacoes.decisao_atendimento
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_produtor
    USING (
        EXISTS (
            SELECT 1 FROM p16_solicitacoes.solicitacao_atendimento s
            WHERE s.solicitacao_id = decisao_atendimento.solicitacao_id
              AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM p16_solicitacoes.solicitacao_atendimento s
            WHERE s.solicitacao_id = decisao_atendimento.solicitacao_id
              AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)
        )
    );

CREATE POLICY pol_p16_encaminhamento ON p16_solicitacoes.encaminhamento_atendimento
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_produtor
    USING (
        EXISTS (
            SELECT 1 FROM p16_solicitacoes.solicitacao_atendimento s
            WHERE s.solicitacao_id = encaminhamento_atendimento.solicitacao_id
              AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM p16_solicitacoes.solicitacao_atendimento s
            WHERE s.solicitacao_id = encaminhamento_atendimento.solicitacao_id
              AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)
        )
    );

CREATE POLICY pol_p16_providencia ON p16_solicitacoes.providencia_protetiva_urgente
    FOR ALL
    TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica
    USING (
        EXISTS (
            SELECT 1 FROM p16_solicitacoes.solicitacao_atendimento s
            WHERE s.solicitacao_id = providencia_protetiva_urgente.solicitacao_id
              AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM p16_solicitacoes.solicitacao_atendimento s
            WHERE s.solicitacao_id = providencia_protetiva_urgente.solicitacao_id
              AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)
        )
    );

-- Politica administrativa de leitura/escrita para o papel proprietario (postgres/supabase_admin)
-- Nota: postgres ja possui BYPASSRLS no Supabase; as politicas acima aplicam-se
-- integralmente aos 6 papeis de negocio criados com NOBYPASSRLS.
