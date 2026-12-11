-- ============================================================================
-- PROJETO ACADEMICO DE BANCO DE DADOS - SILVIPRO (P06, P12, P14 e P16)
-- Arquivo: sql/03_regras_negocio.sql
-- Objetivo: Implementacao das regras de negocio via funcoes, triggers e views
--           com security_invoker = true (compativel com RLS no Supabase).
-- ============================================================================

-- ============================================================================
-- 1. REGRAS DE NEGOCIO DO NUCLEO E DO MODELO P06 (OPERACAO DE CAMPO)
-- ============================================================================

-- 1.1 Validacao de transicoes de estado da atividade de manejo (OBJ-06, RN-P06-05)
CREATE OR REPLACE FUNCTION p06_operacao.fn_validar_transicao_atividade()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, core, p06_operacao, p14_veterinario
AS $$
BEGIN
    IF OLD.status = NEW.status THEN
        RETURN NEW;
    END IF;

    -- RN-P06-05: Atividade concluida ou cancelada nao reabre (E02-P12, E03-P08)
    IF OLD.status IN ('concluida', 'cancelada') THEN
        RAISE EXCEPTION 'RN-P06-05 violada: atividade % em status "%" e definitiva e nao pode ser reaberta ou alterada para "%".',
            OLD.codigo, OLD.status, NEW.status;
    END IF;

    -- RN-P06-05: Nao cancelar aguardando_conferencia (oculta divergencia) nem direto de em_execucao (deve suspender antes)
    IF NEW.status = 'cancelada' THEN
        IF OLD.status NOT IN ('planejada', 'liberada', 'suspensa') THEN
            RAISE EXCEPTION 'RN-P06-05 violada: atividade % em status "%" nao pode ser cancelada diretamente (exige suspensao previa ou conferencia).',
                OLD.codigo, OLD.status;
        END IF;
        IF NEW.motivo_cancelamento IS NULL OR btrim(NEW.motivo_cancelamento) = '' THEN
            RAISE EXCEPTION 'RN-P06-05 violada: cancelamento da atividade % exige motivo_cancelamento obrigatorio.', OLD.codigo;
        END IF;
    END IF;

    -- Transicoes permitidas pela maquina de estados OBJ-06 (E03-P04, RC06)
    IF OLD.status = 'planejada' AND NEW.status NOT IN ('liberada', 'cancelada') THEN
        RAISE EXCEPTION 'OBJ-06 violada: transicao invalida de "planejada" para "%".', NEW.status;
    ELSIF OLD.status = 'liberada' AND NEW.status NOT IN ('em_execucao', 'suspensa', 'cancelada') THEN
        RAISE EXCEPTION 'OBJ-06 violada: transicao invalida de "liberada" para "%".', NEW.status;
    ELSIF OLD.status = 'em_execucao' AND NEW.status NOT IN ('suspensa', 'aguardando_conferencia') THEN
        RAISE EXCEPTION 'OBJ-06 violada: transicao invalida de "em_execucao" para "%" (termino informado leva a aguardando_conferencia; nao conclui diretamente).', NEW.status;
    ELSIF OLD.status = 'suspensa' AND NEW.status NOT IN ('liberada', 'planejada', 'cancelada') THEN
        RAISE EXCEPTION 'OBJ-06 violada: transicao invalida de "suspensa" para "%".', NEW.status;
    ELSIF OLD.status = 'aguardando_conferencia' AND NEW.status NOT IN ('planejada', 'concluida') THEN
        RAISE EXCEPTION 'OBJ-06 violada: transicao invalida de "aguardando_conferencia" para "%".', NEW.status;
    END IF;

    IF NEW.status = 'concluida' AND NEW.concluida_em IS NULL THEN
        NEW.concluida_em := NOW();
    END IF;

    IF NEW.status = 'cancelada' AND NEW.cancelado_em IS NULL THEN
        NEW.cancelado_em := NOW();
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_transicao_atividade ON core.atividade_manejo;
CREATE TRIGGER trg_validar_transicao_atividade
    BEFORE UPDATE ON core.atividade_manejo
    FOR EACH ROW
    EXECUTE FUNCTION p06_operacao.fn_validar_transicao_atividade();

-- 1.2 Validacao da liberacao de atividade (RN-P06-01, TR-01, TR-03, DN-P14-05, E04-P07, E08-P07)
CREATE OR REPLACE FUNCTION p06_operacao.fn_validar_liberacao_atividade()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, core, p06_operacao, p14_veterinario
AS $$
DECLARE
    v_ativ           core.atividade_manejo%ROWTYPE;
    v_vinculo_ativo  BOOLEAN;
    v_ori_status     VARCHAR(20);
    v_papel_tec      VARCHAR(30);
    v_status_tec     VARCHAR(20);
    v_papel_gest     VARCHAR(30);
    v_status_gest    VARCHAR(20);
    v_restricao_qtd  INTEGER;
BEGIN
    SELECT * INTO v_ativ FROM core.atividade_manejo WHERE atividade_id = NEW.atividade_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Atividade % inexistente.', NEW.atividade_id;
    END IF;

    -- Somente atividades planejadas ou suspensas podem receber nova liberacao
    IF v_ativ.status NOT IN ('planejada', 'suspensa') THEN
        RAISE EXCEPTION 'RN-P06-01 violada: atividade % em status "%" nao pode receber nova liberacao.',
            v_ativ.codigo, v_ativ.status;
    END IF;

    -- TR-01: Unidade deve possuir vinculo ativo com a organizacao
    SELECT EXISTS (
        SELECT 1 FROM core.vinculo_acompanhamento
        WHERE organizacao_id = v_ativ.organizacao_id
          AND unidade_id     = v_ativ.unidade_id
          AND status         = 'ativo'
    ) INTO v_vinculo_ativo;

    IF NOT v_vinculo_ativo THEN
        RAISE EXCEPTION 'TR-01 violada: nao e permitido liberar atividade rotineira sem vinculo ativo da unidade %.', v_ativ.unidade_id;
    END IF;

    -- Verificar papeis e situacao ativa dos responsaveis pela dupla confirmacao
    SELECT papel_negocio, status INTO v_papel_tec, v_status_tec
    FROM core.participacao_organizacional WHERE participacao_id = NEW.tecnico_verificador_id;

    IF v_status_tec <> 'ativa' OR v_papel_tec NOT IN ('tecnico', 'responsavel_tecnica') THEN
        RAISE EXCEPTION 'E01-P10 violada: verificacao tecnica exige participacao ativa com papel tecnico ou responsavel_tecnica.';
    END IF;

    SELECT papel_negocio, status INTO v_papel_gest, v_status_gest
    FROM core.participacao_organizacional WHERE participacao_id = NEW.gestor_liberador_id;

    IF v_status_gest <> 'ativa' OR v_papel_gest <> 'gestor' THEN
        RAISE EXCEPTION 'E02-P11 violada: liberacao operacional da atividade e exclusiva do papel gestor ativo.';
    END IF;

    -- E04-P07 / TR-03: Versao de orientacao associada nao pode estar retirada, rejeitada ou devolvida
    IF COALESCE(NEW.versao_orientacao_id, v_ativ.versao_orientacao_id) IS NOT NULL THEN
        SELECT status INTO v_ori_status
        FROM core.versao_orientacao
        WHERE versao_orientacao_id = COALESCE(NEW.versao_orientacao_id, v_ativ.versao_orientacao_id);

        IF v_ori_status <> 'validada' THEN
            RAISE EXCEPTION 'TR-03 / E04-P07 violada: nao e permitido liberar atividade usando versao de orientacao com status "%".', v_ori_status;
        END IF;
    END IF;

    -- Integracao P14 -> P06 (DN-P14-05, E08-P07, E08-P15):
    -- Restricao veterinaria vigente sobre o lote animal impede liberacao da atividade
    IF v_ativ.lote_animal_id IS NOT NULL THEN
        SELECT COUNT(*) INTO v_restricao_qtd
        FROM p14_veterinario.restricao_veterinaria
        WHERE lote_animal_id = v_ativ.lote_animal_id
          AND status = 'vigente';

        IF v_restricao_qtd > 0 THEN
            RAISE EXCEPTION 'DN-P14-05 / E08-P07 violada: existe(m) % restricao(oes) veterinaria(s) vigente(s) impedindo a liberacao de atividade sobre o lote animal %.',
                v_restricao_qtd, v_ativ.lote_animal_id;
        END IF;
    END IF;

    -- Encerra vigencia de liberacoes anteriores da mesma atividade
    UPDATE p06_operacao.liberacao_atividade
    SET vigente = FALSE
    WHERE atividade_id = NEW.atividade_id AND vigente = TRUE;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_liberacao_atividade ON p06_operacao.liberacao_atividade;
CREATE TRIGGER trg_validar_liberacao_atividade
    BEFORE INSERT ON p06_operacao.liberacao_atividade
    FOR EACH ROW
    EXECUTE FUNCTION p06_operacao.fn_validar_liberacao_atividade();

-- 1.3 Validacao de registro de execucao (RN-P06-01: exige liberacao vigente e atividade liberada/em_execucao)
CREATE OR REPLACE FUNCTION p06_operacao.fn_validar_registro_execucao()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, core, p06_operacao
AS $$
DECLARE
    v_ativ_status VARCHAR(25);
    v_lib_vigente BOOLEAN;
    v_lib_ativ    BIGINT;
BEGIN
    SELECT status INTO v_ativ_status
    FROM core.atividade_manejo WHERE atividade_id = NEW.atividade_id;

    IF v_ativ_status NOT IN ('liberada', 'em_execucao') THEN
        RAISE EXCEPTION 'RN-P06-01 violada: execucao so pode ser registrada para atividade em status "liberada" ou "em_execucao" (atual: "%").',
            v_ativ_status;
    END IF;

    SELECT vigente, atividade_id INTO v_lib_vigente, v_lib_ativ
    FROM p06_operacao.liberacao_atividade WHERE liberacao_id = NEW.liberacao_id;

    IF v_lib_ativ <> NEW.atividade_id OR v_lib_vigente IS NOT TRUE THEN
        RAISE EXCEPTION 'RN-P06-01 violada: liberacao % nao pertence a atividade % ou nao esta vigente.',
            NEW.liberacao_id, NEW.atividade_id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_registro_execucao ON p06_operacao.registro_execucao;
CREATE TRIGGER trg_validar_registro_execucao
    BEFORE INSERT ON p06_operacao.registro_execucao
    FOR EACH ROW
    EXECUTE FUNCTION p06_operacao.fn_validar_registro_execucao();

-- 1.4 Validacao da conferencia tecnica de execucao (RN-P06-02, RN-P06-03, R049, DN-P06-08)
CREATE OR REPLACE FUNCTION p06_operacao.fn_validar_conferencia_execucao()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, core, p06_operacao
AS $$
DECLARE
    v_papel_conf   VARCHAR(30);
    v_status_conf  VARCHAR(20);
    v_exec         p06_operacao.registro_execucao%ROWTYPE;
    v_ori_status   VARCHAR(20);
    v_papel_rt     VARCHAR(30);
BEGIN
    SELECT papel_negocio, status INTO v_papel_conf, v_status_conf
    FROM core.participacao_organizacional WHERE participacao_id = NEW.conferente_id;

    -- R049 / E03-P07: Conferencia exige tecnico habilitado; executor nao aprova o proprio trabalho
    IF v_status_conf <> 'ativa' OR v_papel_conf NOT IN ('tecnico', 'responsavel_tecnica') THEN
        RAISE EXCEPTION 'R049 / E03-P07 violada: conferencia de execucao exige participacao ativa com papel tecnico ou responsavel_tecnica (papel informado: "%").',
            COALESCE(v_papel_conf, 'desconhecido');
    END IF;

    SELECT * INTO v_exec FROM p06_operacao.registro_execucao WHERE registro_execucao_id = NEW.registro_execucao_id;
    IF v_exec.atividade_id <> NEW.atividade_id THEN
        RAISE EXCEPTION 'Inconsistencia: registro_execucao % nao pertence a atividade %.', NEW.registro_execucao_id, NEW.atividade_id;
    END IF;

    IF v_exec.termino_informado IS NOT TRUE THEN
        RAISE EXCEPTION 'RN-P06-02 violada: conferencia exige termino informado no registro de execucao %.', NEW.registro_execucao_id;
    END IF;

    -- DN-P06-08 (Cenario 14.3.7): se a orientacao usada foi retirada apos execucao,
    -- conclusao exige parecer previo da Responsavel Tecnica (Camila)
    IF NEW.resultado = 'concluida' AND v_exec.versao_orientacao_usada_id IS NOT NULL THEN
        SELECT status INTO v_ori_status
        FROM core.versao_orientacao WHERE versao_orientacao_id = v_exec.versao_orientacao_usada_id;

        IF v_ori_status = 'retirada' THEN
            IF NEW.parecer_rt_participacao_id IS NULL OR NEW.parecer_rt_texto IS NULL THEN
                RAISE EXCEPTION 'DN-P06-08 violada: a versao de orientacao usada foi retirada; conclusao bloqueada ate registro de parecer da Responsavel Tecnica.';
            END IF;
            SELECT papel_negocio INTO v_papel_rt
            FROM core.participacao_organizacional WHERE participacao_id = NEW.parecer_rt_participacao_id;
            IF v_papel_rt <> 'responsavel_tecnica' THEN
                RAISE EXCEPTION 'DN-P06-08 violada: o parecer de avaliacao apos retirada de orientacao deve ser emitido por responsavel_tecnica.';
            END IF;
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_conferencia_execucao ON p06_operacao.conferencia_execucao;
CREATE TRIGGER trg_validar_conferencia_execucao
    BEFORE INSERT ON p06_operacao.conferencia_execucao
    FOR EACH ROW
    EXECUTE FUNCTION p06_operacao.fn_validar_conferencia_execucao();

-- ============================================================================
-- 2. REGRAS DE NEGOCIO DO MODELO P12 (MUDAS FLORESTAIS)
-- ============================================================================

-- 2.1 Validacao da conferencia de recebimento e substituicao tecnica (RN-P12-04)
CREATE OR REPLACE FUNCTION p12_mudas.fn_validar_conferencia_recebimento()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, core, p12_mudas
AS $$
DECLARE
    v_papel_rt VARCHAR(30);
    v_status_rt VARCHAR(20);
BEGIN
    IF NEW.proposta_substituicao = TRUE AND NEW.decisao_rt_substituicao IN ('aprovada', 'recusada') THEN
        IF NEW.rt_participacao_id IS NULL THEN
            RAISE EXCEPTION 'RN-P12-04 violada: decisao sobre substituicao de especie/lote exige rt_participacao_id da Responsavel Tecnica.';
        END IF;
        SELECT papel_negocio, status INTO v_papel_rt, v_status_rt
        FROM core.participacao_organizacional WHERE participacao_id = NEW.rt_participacao_id;

        IF v_status_rt <> 'ativa' OR v_papel_rt <> 'responsavel_tecnica' THEN
            RAISE EXCEPTION 'RN-P12-04 violada: somente responsavel_tecnica ativa pode decidir substituicao tecnica de mudas (papel informado: "%").',
                COALESCE(v_papel_rt, 'desconhecido');
        END IF;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_conferencia_recebimento ON p12_mudas.conferencia_recebimento;
CREATE TRIGGER trg_validar_conferencia_recebimento
    BEFORE INSERT OR UPDATE ON p12_mudas.conferencia_recebimento
    FOR EACH ROW
    EXECUTE FUNCTION p12_mudas.fn_validar_conferencia_recebimento();

-- 2.2 Validacao de uso efetivo de mudas em atividade (RN-P12-02, DN-P12-04, DN-P12-05)
CREATE OR REPLACE FUNCTION p12_mudas.fn_validar_uso_muda()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, core, p12_mudas
AS $$
DECLARE
    v_item         p12_mudas.item_entrega%ROWTYPE;
    v_total_usado  INTEGER;
BEGIN
    SELECT * INTO v_item FROM p12_mudas.item_entrega WHERE item_entrega_id = NEW.item_entrega_id;
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Item de entrega % inexistente.', NEW.item_entrega_id;
    END IF;

    -- RN-P12-02 / DN-P12-05: Material divergente, pendente ou bloqueado nao pode ser utilizado
    IF v_item.situacao_conferencia NOT IN ('conforme', 'substituicao_aprovada') THEN
        RAISE EXCEPTION 'RN-P12-02 / DN-P12-05 violada: item de entrega % esta em situacao "%" e nao possui autorizacao para uso em campo.',
            v_item.item_entrega_id, v_item.situacao_conferencia;
    END IF;

    IF v_item.quantidade_conferida_disponivel IS NULL THEN
        RAISE EXCEPTION 'DN-P12-05 violada: item % nao possui quantidade_conferida_disponivel registrada.', v_item.item_entrega_id;
    END IF;

    -- DN-P12-04: Total utilizado confirmado nao pode superar a quantidade conferida disponivel
    SELECT COALESCE(SUM(quantidade_utilizada), 0) INTO v_total_usado
    FROM p12_mudas.uso_muda_atividade
    WHERE item_entrega_id = NEW.item_entrega_id
      AND uso_muda_id <> COALESCE(NEW.uso_muda_id, -1);

    IF (v_total_usado + NEW.quantidade_utilizada) > v_item.quantidade_conferida_disponivel THEN
        RAISE EXCEPTION 'DN-P12-04 violada: uso acumulado (% + % = %) excede a quantidade conferida disponivel (%) do item %.',
            v_total_usado, NEW.quantidade_utilizada, (v_total_usado + NEW.quantidade_utilizada),
            v_item.quantidade_conferida_disponivel, v_item.item_entrega_id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_uso_muda ON p12_mudas.uso_muda_atividade;
CREATE TRIGGER trg_validar_uso_muda
    BEFORE INSERT OR UPDATE ON p12_mudas.uso_muda_atividade
    FOR EACH ROW
    EXECUTE FUNCTION p12_mudas.fn_validar_uso_muda();

-- ============================================================================
-- 3. REGRAS DE NEGOCIO DO MODELO P14 (PARECER VETERINARIO)
-- ============================================================================

-- 3.1 Imutabilidade das manifestacoes de parecer (RN-P14-03, E08-P09, DN-P14-06)
CREATE OR REPLACE FUNCTION p14_veterinario.fn_impedir_alteracao_manifestacao()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, p14_veterinario
AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        RAISE EXCEPTION 'RN-P14-03 / DN-P14-06 violada: manifestacoes de parecer veterinario nao podem ser excluidas; emita nova retificacao preservando o historico.';
    END IF;

    -- Permite apenas desmarcar vigencia quando substituida por nova emissao
    IF NEW.conclusao IS DISTINCT FROM OLD.conclusao
       OR NEW.limites_parecer IS DISTINCT FROM OLD.limites_parecer
       OR NEW.trecho_fundamento IS DISTINCT FROM OLD.trecho_fundamento
       OR NEW.data_emissao_profissional IS DISTINCT FROM OLD.data_emissao_profissional
       OR NEW.numero_emissao IS DISTINCT FROM OLD.numero_emissao
       OR NEW.parecer_id IS DISTINCT FROM OLD.parecer_id THEN
        RAISE EXCEPTION 'RN-P14-03 / E08-P09 violada: manifestacao % ja registrada e imutavel; crie nova emissao referenciando manifestacao_anterior_id.',
            OLD.manifestacao_id;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_impedir_alteracao_manifestacao ON p14_veterinario.manifestacao_parecer;
CREATE TRIGGER trg_impedir_alteracao_manifestacao
    BEFORE UPDATE OR DELETE ON p14_veterinario.manifestacao_parecer
    FOR EACH ROW
    EXECUTE FUNCTION p14_veterinario.fn_impedir_alteracao_manifestacao();

-- ============================================================================
-- 4. REGRAS DE NEGOCIO DO MODELO P16 (SOLICITACOES DE ATENDIMENTO)
-- ============================================================================

-- 4.1 Validacao de solicitacao: nao cancelar apos encaminhada e proibir ciclo em duplicidade (DN-P16-01, DN-P16-04)
CREATE OR REPLACE FUNCTION p16_solicitacoes.fn_validar_solicitacao()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, p16_solicitacoes
AS $$
DECLARE
    v_cursor BIGINT;
    v_passos INTEGER := 0;
BEGIN
    -- DN-P16-01: Apos encaminhar, desistencia e tratada nos atendimentos gerados, sem cancelar o pedido retroativamente
    IF TG_OP = 'UPDATE' AND OLD.status = 'encaminhada' AND NEW.status = 'cancelada' THEN
        RAISE EXCEPTION 'DN-P16-01 violada: solicitacao % ja foi encaminhada e nao pode ser cancelada retroativamente.', OLD.codigo;
    END IF;

    -- DN-P16-04: Impedir ciclos na cadeia de duplicidade (A -> B -> A)
    IF NEW.solicitacao_referencia_id IS NOT NULL THEN
        v_cursor := NEW.solicitacao_referencia_id;
        WHILE v_cursor IS NOT NULL AND v_passos < 50 LOOP
            IF v_cursor = NEW.solicitacao_id THEN
                RAISE EXCEPTION 'DN-P16-04 violada: ciclo detectado na referencia de duplicidade da solicitacao %.', NEW.codigo;
            END IF;
            SELECT solicitacao_referencia_id INTO v_cursor
            FROM p16_solicitacoes.solicitacao_atendimento
            WHERE solicitacao_id = v_cursor;
            v_passos := v_passos + 1;
        END LOOP;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_solicitacao ON p16_solicitacoes.solicitacao_atendimento;
CREATE TRIGGER trg_validar_solicitacao
    BEFORE INSERT OR UPDATE ON p16_solicitacoes.solicitacao_atendimento
    FOR EACH ROW
    EXECUTE FUNCTION p16_solicitacoes.fn_validar_solicitacao();

-- 4.2 Validacao da decisao institucional de atendimento (R119, E02-P31)
CREATE OR REPLACE FUNCTION p16_solicitacoes.fn_validar_decisao_atendimento()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = pg_catalog, core, p16_solicitacoes
AS $$
DECLARE
    v_papel  VARCHAR(30);
    v_status VARCHAR(20);
BEGIN
    SELECT papel_negocio, status INTO v_papel, v_status
    FROM core.participacao_organizacional WHERE participacao_id = NEW.gestor_decisor_id;

    IF v_status <> 'ativa' OR v_papel <> 'gestor' THEN
        RAISE EXCEPTION 'R119 / E02-P31 violada: decisao institucional sobre solicitacao de atendimento pertence exclusivamente ao papel gestor ativo.';
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_validar_decisao_atendimento ON p16_solicitacoes.decisao_atendimento;
CREATE TRIGGER trg_validar_decisao_atendimento
    BEFORE INSERT ON p16_solicitacoes.decisao_atendimento
    FOR EACH ROW
    EXECUTE FUNCTION p16_solicitacoes.fn_validar_decisao_atendimento();

-- ============================================================================
-- 5. VIEWS OPERACIONAIS E ANALITICAS (WITH security_invoker = true para RLS)
-- ============================================================================

-- 5.1 Resumo de unidades e vinculos ativos
CREATE OR REPLACE VIEW core.vw_resumo_unidades_vinculos
WITH (security_invoker = true) AS
SELECT
    o.codigo        AS organizacao_codigo,
    o.nome          AS organizacao_nome,
    u.unidade_id,
    u.codigo        AS unidade_codigo,
    u.nome          AS unidade_nome,
    u.municipio,
    u.uf,
    v.status        AS status_vinculo,
    v.data_inicio   AS vinculo_inicio,
    v.data_fim      AS vinculo_fim
FROM core.vinculo_acompanhamento v
JOIN core.organizacao o       ON o.organizacao_id = v.organizacao_id
JOIN core.unidade_produtiva u ON u.unidade_id     = v.unidade_id;

-- 5.2 Painel consolidado P06: Atividades, execucoes e conferencias
CREATE OR REPLACE VIEW p06_operacao.vw_atividades_execucao_conferencia
WITH (security_invoker = true) AS
SELECT
    a.atividade_id,
    a.codigo             AS atividade_codigo,
    u.nome               AS unidade_nome,
    ar.nome              AS area_nome,
    a.tipo_atividade,
    a.status             AS status_atividade,
    a.quantidade_prevista,
    a.unidade_medida,
    COUNT(DISTINCT re.registro_execucao_id) AS total_execucoes,
    COUNT(DISTINCT ce.conferencia_id)       AS total_conferencias,
    MAX(ce.data_conferencia)                AS ultima_conferencia
FROM core.atividade_manejo a
JOIN core.unidade_produtiva u        ON u.unidade_id = a.unidade_id
LEFT JOIN core.area_manejo ar        ON ar.area_id   = a.area_id
LEFT JOIN p06_operacao.registro_execucao re    ON re.atividade_id = a.atividade_id
LEFT JOIN p06_operacao.conferencia_execucao ce ON ce.atividade_id = a.atividade_id
GROUP BY a.atividade_id, a.codigo, u.nome, ar.nome, a.tipo_atividade,
         a.status, a.quantidade_prevista, a.unidade_medida;

-- 5.3 Painel P12: Saldo de uso de mudas conferidas (sem configurar ERP/estoque comercial)
CREATE OR REPLACE VIEW p12_mudas.vw_saldo_uso_mudas_conferidas
WITH (security_invoker = true) AS
SELECT
    e.codigo_entrega,
    e.data_chegada,
    u.nome                                  AS unidade_nome,
    f.nome_viveiro                          AS fornecedor_nome,
    COALESCE(l.codigo_lote_fornecedor, 'NAO_IDENTIFICADO') AS codigo_lote,
    ie.item_entrega_id,
    ie.especie_declarada,
    ie.quantidade_declarada,
    ie.quantidade_conferida_disponivel,
    ie.situacao_conferencia,
    COALESCE(SUM(um.quantidade_utilizada), 0) AS total_utilizado_campo,
    CASE
        WHEN ie.quantidade_conferida_disponivel IS NULL THEN NULL
        ELSE ie.quantidade_conferida_disponivel - COALESCE(SUM(um.quantidade_utilizada), 0)
    END AS saldo_conferido_nao_aplicado
FROM p12_mudas.item_entrega ie
JOIN p12_mudas.entrega_mudas e       ON e.entrega_id    = ie.entrega_id
JOIN core.unidade_produtiva u        ON u.unidade_id    = e.unidade_id
JOIN p12_mudas.fornecedor f          ON f.fornecedor_id = e.fornecedor_id
LEFT JOIN p12_mudas.lote_mudas l     ON l.lote_mudas_id = ie.lote_mudas_id
LEFT JOIN p12_mudas.uso_muda_atividade um ON um.item_entrega_id = ie.item_entrega_id
GROUP BY e.codigo_entrega, e.data_chegada, u.nome, f.nome_viveiro,
         l.codigo_lote_fornecedor, ie.item_entrega_id, ie.especie_declarada,
         ie.quantidade_declarada, ie.quantidade_conferida_disponivel, ie.situacao_conferencia;

-- 5.4 Painel P14: Restricoes veterinarias vigentes sobre lotes animais
CREATE OR REPLACE VIEW p14_veterinario.vw_restricoes_veterinarias_vigentes
WITH (security_invoker = true) AS
SELECT
    rv.restricao_id,
    pv.codigo                 AS parecer_codigo,
    mp.numero_emissao,
    p_aut.nome_completo       AS autora_profissional,
    p_aut.registro_profissional,
    u.nome                    AS unidade_nome,
    la.codigo_lote,
    la.categoria              AS categoria_lote,
    rv.descricao_restricao,
    rv.data_inicio_vigencia,
    rv.data_fim_prevista,
    rv.condicao_cessacao,
    rv.status
FROM p14_veterinario.restricao_veterinaria rv
JOIN p14_veterinario.manifestacao_parecer mp ON mp.manifestacao_id = rv.manifestacao_id
JOIN p14_veterinario.parecer_veterinario pv  ON pv.parecer_id      = mp.parecer_id
JOIN core.pessoa p_aut                       ON p_aut.pessoa_id    = pv.autora_profissional_id
JOIN core.lote_animal la                     ON la.lote_animal_id  = rv.lote_animal_id
JOIN core.unidade_produtiva u                ON u.unidade_id       = la.unidade_id
WHERE rv.status = 'vigente';

-- 5.5 Painel P16: Triagem, decisao e encaminhamentos de solicitacoes
CREATE OR REPLACE VIEW p16_solicitacoes.vw_painel_triagem_encaminhamentos
WITH (security_invoker = true) AS
SELECT
    s.solicitacao_id,
    s.codigo               AS solicitacao_codigo,
    u.nome                 AS unidade_nome,
    p_sol.nome_completo    AS solicitante_nome,
    s.urgencia_percebida,
    s.prioridade_atribuida,
    s.status               AS status_solicitacao,
    s.solicitacao_referencia_id,
    d.tipo_decisao,
    COUNT(DISTINCT enc.encaminhamento_id) AS total_encaminhamentos,
    COUNT(DISTINCT pp.providencia_id)     AS total_providencias_urgentes
FROM p16_solicitacoes.solicitacao_atendimento s
JOIN core.unidade_produtiva u ON u.unidade_id = s.unidade_id
JOIN core.pessoa p_sol        ON p_sol.pessoa_id = s.solicitante_pessoa_id
LEFT JOIN p16_solicitacoes.decisao_atendimento d          ON d.solicitacao_id   = s.solicitacao_id
LEFT JOIN p16_solicitacoes.encaminhamento_atendimento enc ON enc.solicitacao_id = s.solicitacao_id
LEFT JOIN p16_solicitacoes.providencia_protetiva_urgente pp ON pp.solicitacao_id = s.solicitacao_id
GROUP BY s.solicitacao_id, s.codigo, u.nome, p_sol.nome_completo,
         s.urgencia_percebida, s.prioridade_atribuida, s.status,
         s.solicitacao_referencia_id, d.tipo_decisao;
