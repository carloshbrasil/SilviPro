--
-- PostgreSQL database dump
--

\restrict zx0ibvrbR5oUYjPFVAhGw06ZS429gKFaF3yC9aMEYgFTedZUNyX9l4lnNwA8cP8

-- Dumped from database version 18.6
-- Dumped by pg_dump version 18.6

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET transaction_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: core; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA core;


--
-- Name: SCHEMA core; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA core IS 'Nucleo institucional e operacional compartilhado pelos modelos P06, P12, P14 e P16 do SilviPro (organizacoes, unidades, vinculos, pessoas, participacoes, areas, lotes, orientacoes, atividades, ocorrencias, visitas e evidencias).';


--
-- Name: p06_operacao; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA p06_operacao;


--
-- Name: SCHEMA p06_operacao; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA p06_operacao IS 'Modelo de negocio P06: liberacoes, periodos de execucao, participantes, suspensoes, evidencias, conferencias tecnicas e avaliacoes agronomicas posteriores (Caderno v1.17, Cap. 14).';


--
-- Name: p12_mudas; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA p12_mudas;


--
-- Name: SCHEMA p12_mudas; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA p12_mudas IS 'Modelo de negocio P12: fornecedores, lotes de mudas, documentos de origem, entregas, itens recebidos, conferencias de recebimento e registro de uso em atividades de campo (Caderno v1.17, Cap. 20).';


--
-- Name: p14_veterinario; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA p14_veterinario;


--
-- Name: SCHEMA p14_veterinario; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA p14_veterinario IS 'Modelo de negocio P14: solicitacoes de parecer, pareceres veterinarios externos, manifestacoes versionadas, restricoes sobre lotes animais e incorporacoes ao acompanhamento (Caderno v1.17, Cap. 22).';


--
-- Name: p16_solicitacoes; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA p16_solicitacoes;


--
-- Name: SCHEMA p16_solicitacoes; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON SCHEMA p16_solicitacoes IS 'Modelo de negocio P16: solicitacoes de atendimento tecnico, complementos, triagens tecnicas, decisoes institucionais, encaminhamentos e providencias protetivas urgentes (Caderno v1.17, Cap. 24).';


--
-- Name: fn_acesso_unidade_autorizado(bigint, bigint); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.fn_acesso_unidade_autorizado(p_org_id bigint, p_unidade_id bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'core'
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


--
-- Name: fn_acesso_unidade_qualquer_org(bigint); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.fn_acesso_unidade_qualquer_org(p_unidade_id bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'core'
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


--
-- Name: fn_organizacao_atual_id(); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.fn_organizacao_atual_id() RETURNS bigint
    LANGUAGE sql STABLE
    AS $$
    SELECT NULLIF(current_setting('app.current_organizacao_id', true), '')::BIGINT;
$$;


--
-- Name: fn_participacao_ativa_na_org(bigint); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.fn_participacao_ativa_na_org(p_org_id bigint) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'core'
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


--
-- Name: fn_pessoa_atual_id(); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.fn_pessoa_atual_id() RETURNS bigint
    LANGUAGE sql STABLE
    AS $$
    SELECT NULLIF(current_setting('app.current_pessoa_id', true), '')::BIGINT;
$$;


--
-- Name: fn_validar_conferencia_execucao(); Type: FUNCTION; Schema: p06_operacao; Owner: -
--

CREATE FUNCTION p06_operacao.fn_validar_conferencia_execucao() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'core', 'p06_operacao'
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


--
-- Name: fn_validar_liberacao_atividade(); Type: FUNCTION; Schema: p06_operacao; Owner: -
--

CREATE FUNCTION p06_operacao.fn_validar_liberacao_atividade() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'core', 'p06_operacao', 'p14_veterinario'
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


--
-- Name: fn_validar_registro_execucao(); Type: FUNCTION; Schema: p06_operacao; Owner: -
--

CREATE FUNCTION p06_operacao.fn_validar_registro_execucao() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'core', 'p06_operacao'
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


--
-- Name: fn_validar_transicao_atividade(); Type: FUNCTION; Schema: p06_operacao; Owner: -
--

CREATE FUNCTION p06_operacao.fn_validar_transicao_atividade() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'core', 'p06_operacao', 'p14_veterinario'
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


--
-- Name: fn_validar_conferencia_recebimento(); Type: FUNCTION; Schema: p12_mudas; Owner: -
--

CREATE FUNCTION p12_mudas.fn_validar_conferencia_recebimento() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'core', 'p12_mudas'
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


--
-- Name: fn_validar_uso_muda(); Type: FUNCTION; Schema: p12_mudas; Owner: -
--

CREATE FUNCTION p12_mudas.fn_validar_uso_muda() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'core', 'p12_mudas'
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


--
-- Name: fn_impedir_alteracao_manifestacao(); Type: FUNCTION; Schema: p14_veterinario; Owner: -
--

CREATE FUNCTION p14_veterinario.fn_impedir_alteracao_manifestacao() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'p14_veterinario'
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


--
-- Name: fn_validar_decisao_atendimento(); Type: FUNCTION; Schema: p16_solicitacoes; Owner: -
--

CREATE FUNCTION p16_solicitacoes.fn_validar_decisao_atendimento() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'core', 'p16_solicitacoes'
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


--
-- Name: fn_validar_solicitacao(); Type: FUNCTION; Schema: p16_solicitacoes; Owner: -
--

CREATE FUNCTION p16_solicitacoes.fn_validar_solicitacao() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'p16_solicitacoes'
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


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: area_manejo; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.area_manejo (
    area_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    codigo character varying(30) NOT NULL,
    nome character varying(120) NOT NULL,
    tipo_area character varying(30) NOT NULL,
    area_hectares numeric(10,2),
    origem_medida_area character varying(20),
    CONSTRAINT area_manejo_area_hectares_check CHECK (((area_hectares IS NULL) OR (area_hectares > (0)::numeric))),
    CONSTRAINT area_manejo_origem_medida_area_check CHECK (((origem_medida_area IS NULL) OR ((origem_medida_area)::text = ANY ((ARRAY['informada'::character varying, 'medida'::character varying, 'calculada'::character varying])::text[])))),
    CONSTRAINT area_manejo_tipo_area_check CHECK (((tipo_area)::text = ANY ((ARRAY['piquete'::character varying, 'talhao'::character varying, 'faixa'::character varying, 'bosquete'::character varying, 'renque'::character varying, 'unidade_inteira'::character varying])::text[])))
);

ALTER TABLE ONLY core.area_manejo FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE area_manejo; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.area_manejo IS 'Subdivisao espacial de manejo da unidade (piquete, talhao, renque, faixa ou bosquete).';


--
-- Name: area_manejo_area_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.area_manejo ALTER COLUMN area_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.area_manejo_area_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: atividade_manejo; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.atividade_manejo (
    atividade_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    area_id bigint,
    lote_animal_id bigint,
    versao_orientacao_id bigint,
    atividade_antecedente_id bigint,
    codigo character varying(40) NOT NULL,
    descricao text NOT NULL,
    tipo_atividade character varying(40) NOT NULL,
    quantidade_prevista numeric(12,2),
    unidade_medida character varying(30),
    prazo_previsto date NOT NULL,
    criterio_conclusao text NOT NULL,
    responsavel_principal_id bigint NOT NULL,
    status character varying(25) DEFAULT 'planejada'::character varying NOT NULL,
    motivo_cancelamento text,
    cancelado_por_id bigint,
    cancelado_em timestamp with time zone,
    concluida_em timestamp with time zone,
    CONSTRAINT atividade_manejo_quantidade_prevista_check CHECK (((quantidade_prevista IS NULL) OR (quantidade_prevista >= (0)::numeric))),
    CONSTRAINT atividade_manejo_status_check CHECK (((status)::text = ANY ((ARRAY['planejada'::character varying, 'liberada'::character varying, 'em_execucao'::character varying, 'suspensa'::character varying, 'aguardando_conferencia'::character varying, 'concluida'::character varying, 'cancelada'::character varying])::text[]))),
    CONSTRAINT atividade_manejo_tipo_atividade_check CHECK (((tipo_atividade)::text = ANY ((ARRAY['implantacao_mudas'::character varying, 'manejo_pastagem'::character varying, 'manejo_arboreo'::character varying, 'movimentacao_lote'::character varying, 'medicao'::character varying, 'manutencao'::character varying, 'outro'::character varying])::text[]))),
    CONSTRAINT ck_ativ_nao_autoref CHECK (((atividade_antecedente_id IS NULL) OR (atividade_antecedente_id <> atividade_id))),
    CONSTRAINT ck_ativ_qtd_unidade CHECK (((quantidade_prevista IS NULL) OR (unidade_medida IS NOT NULL)))
);

ALTER TABLE ONLY core.atividade_manejo FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE atividade_manejo; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.atividade_manejo IS 'Trabalho planejado com identidade e maquina de estados propria (OBJ-06). Integrada com P06, P12 (uso de mudas) e P14 (restricoes veterinarias).';


--
-- Name: atividade_manejo_atividade_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.atividade_manejo ALTER COLUMN atividade_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.atividade_manejo_atividade_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: documento_evidencia; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.documento_evidencia (
    evidencia_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    natureza character varying(30) NOT NULL,
    titulo character varying(150) NOT NULL,
    descricao_conteudo text NOT NULL,
    referencia_arquivo_uri text,
    data_fato timestamp with time zone NOT NULL,
    origem_informacao character varying(120) NOT NULL,
    autor_pessoa_id bigint,
    registrador_participacao_id bigint NOT NULL,
    registrado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT documento_evidencia_natureza_check CHECK (((natureza)::text = ANY ((ARRAY['fotografia'::character varying, 'medicao'::character varying, 'relato_identificado'::character varying, 'documento_externo'::character varying, 'laudo_resumo'::character varying])::text[])))
);

ALTER TABLE ONLY core.documento_evidencia FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE documento_evidencia; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.documento_evidencia IS 'Evidencia reutilizavel com autoria, origem e referencia de arquivo/relato (DN-G06, DN-G09).';


--
-- Name: documento_evidencia_evidencia_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.documento_evidencia ALTER COLUMN evidencia_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.documento_evidencia_evidencia_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: lote_animal; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.lote_animal (
    lote_animal_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    area_atual_id bigint,
    codigo_lote character varying(40) NOT NULL,
    categoria character varying(60) NOT NULL,
    efetivo_atual integer NOT NULL,
    ativo boolean DEFAULT true NOT NULL,
    CONSTRAINT lote_animal_efetivo_atual_check CHECK ((efetivo_atual >= 0))
);

ALTER TABLE ONLY core.lote_animal FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE lote_animal; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.lote_animal IS 'Conjunto identificado de animais de manejo acompanhados (DN-G07: efetivo inteiro nao negativo).';


--
-- Name: lote_animal_lote_animal_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.lote_animal ALTER COLUMN lote_animal_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.lote_animal_lote_animal_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: ocorrencia_campo; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.ocorrencia_campo (
    ocorrencia_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    area_id bigint,
    codigo character varying(40) NOT NULL,
    origem_processo character varying(10) NOT NULL,
    descricao text NOT NULL,
    gravidade character varying(20) NOT NULL,
    status character varying(25) DEFAULT 'registrada'::character varying NOT NULL,
    relator_pessoa_id bigint NOT NULL,
    registrador_participacao_id bigint NOT NULL,
    responsavel_analise_id bigint,
    data_fato timestamp with time zone NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ocorrencia_campo_gravidade_check CHECK (((gravidade)::text = ANY ((ARRAY['baixa'::character varying, 'media'::character varying, 'alta'::character varying, 'critica'::character varying])::text[]))),
    CONSTRAINT ocorrencia_campo_origem_processo_check CHECK (((origem_processo)::text = ANY ((ARRAY['P06'::character varying, 'P07'::character varying, 'P12'::character varying, 'P14'::character varying, 'P16'::character varying])::text[]))),
    CONSTRAINT ocorrencia_campo_status_check CHECK (((status)::text = ANY ((ARRAY['registrada'::character varying, 'em_analise'::character varying, 'em_tratamento'::character varying, 'aguardando_verificacao'::character varying, 'encerrada'::character varying])::text[])))
);

ALTER TABLE ONLY core.ocorrencia_campo FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE ocorrencia_campo; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.ocorrencia_campo IS 'Problema ou divergencia com ciclo independente (TR-04). Encerramento nao libera atividade automaticamente.';


--
-- Name: ocorrencia_campo_ocorrencia_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.ocorrencia_campo ALTER COLUMN ocorrencia_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.ocorrencia_campo_ocorrencia_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: organizacao; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.organizacao (
    organizacao_id bigint NOT NULL,
    codigo character varying(30) NOT NULL,
    nome character varying(150) NOT NULL,
    tipo character varying(40) NOT NULL,
    ativa boolean DEFAULT true NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT organizacao_tipo_check CHECK (((tipo)::text = ANY ((ARRAY['instituto'::character varying, 'cooperativa'::character varying, 'associacao'::character varying, 'empresa'::character varying, 'outro'::character varying])::text[])))
);


--
-- Name: TABLE organizacao; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.organizacao IS 'Instituicoes de acompanhamento tecnico (ex.: IAPS). Delimita o isolamento organizacional (DN-G03, E02-P04).';


--
-- Name: organizacao_organizacao_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.organizacao ALTER COLUMN organizacao_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.organizacao_organizacao_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: participacao_organizacional; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.participacao_organizacional (
    participacao_id bigint NOT NULL,
    pessoa_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    papel_negocio character varying(30) NOT NULL,
    status character varying(20) DEFAULT 'proposta'::character varying NOT NULL,
    data_inicio date NOT NULL,
    data_fim date,
    motivo_alteracao text,
    autorizado_por_pessoa_id bigint,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_participacao_datas CHECK (((data_fim IS NULL) OR (data_fim >= data_inicio))),
    CONSTRAINT participacao_organizacional_papel_negocio_check CHECK (((papel_negocio)::text = ANY ((ARRAY['gestor'::character varying, 'tecnico'::character varying, 'responsavel_tecnica'::character varying, 'operador_campo'::character varying, 'produtor'::character varying, 'admin_organizacional'::character varying])::text[]))),
    CONSTRAINT participacao_organizacional_status_check CHECK (((status)::text = ANY ((ARRAY['proposta'::character varying, 'ativa'::character varying, 'suspensa'::character varying, 'recusada'::character varying, 'encerrada'::character varying])::text[])))
);

ALTER TABLE ONLY core.participacao_organizacional FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE participacao_organizacional; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.participacao_organizacional IS 'Vinculo funcional da pessoa na organizacao. Suspensao/desligamento revoga acesso via RLS sem apagar autoria historica (E02-P10, E02-P28).';


--
-- Name: participacao_organizacional_participacao_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.participacao_organizacional ALTER COLUMN participacao_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.participacao_organizacional_participacao_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: participacao_unidade; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.participacao_unidade (
    participacao_unidade_id bigint NOT NULL,
    participacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    representante_produtor boolean DEFAULT false NOT NULL,
    data_inicio date NOT NULL,
    data_fim date,
    fundamento text,
    CONSTRAINT ck_part_unidade_datas CHECK (((data_fim IS NULL) OR (data_fim >= data_inicio)))
);

ALTER TABLE ONLY core.participacao_unidade FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE participacao_unidade; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.participacao_unidade IS 'Unidades autorizadas para cada participacao. Sustenta o isolamento por unidade (E02-P15) e unicidade do representante do produtor (DN-G04).';


--
-- Name: participacao_unidade_participacao_unidade_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.participacao_unidade ALTER COLUMN participacao_unidade_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.participacao_unidade_participacao_unidade_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: pessoa; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.pessoa (
    pessoa_id bigint NOT NULL,
    nome_completo character varying(150) NOT NULL,
    email character varying(150),
    telefone character varying(30),
    registro_profissional character varying(50),
    natureza character varying(25) NOT NULL,
    ativa boolean DEFAULT true NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT pessoa_natureza_check CHECK (((natureza)::text = ANY ((ARRAY['interna'::character varying, 'produtor'::character varying, 'especialista_externa'::character varying, 'fornecedor_externo'::character varying])::text[])))
);


--
-- Name: TABLE pessoa; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.pessoa IS 'Individuo identificavel, independente de papel ou conta de login. Preserva autoria historica e especialistas externos (DD-G03, DN-G06).';


--
-- Name: pessoa_pessoa_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.pessoa ALTER COLUMN pessoa_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.pessoa_pessoa_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: unidade_produtiva; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.unidade_produtiva (
    unidade_id bigint NOT NULL,
    codigo character varying(30) NOT NULL,
    nome character varying(150) NOT NULL,
    localizacao_descricao text NOT NULL,
    municipio character varying(100) NOT NULL,
    uf character(2) NOT NULL,
    finalidade character varying(120) NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT unidade_produtiva_uf_check CHECK ((uf ~ '^[A-Z]{2}$'::text))
);

ALTER TABLE ONLY core.unidade_produtiva FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE unidade_produtiva; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.unidade_produtiva IS 'Propriedade parceira ou unidade institucional acompanhada, independente de vinculos sucessivos (DN-G03).';


--
-- Name: unidade_produtiva_unidade_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.unidade_produtiva ALTER COLUMN unidade_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.unidade_produtiva_unidade_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: versao_orientacao; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.versao_orientacao (
    versao_orientacao_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    area_id bigint,
    codigo_orientacao character varying(40) NOT NULL,
    numero_versao integer NOT NULL,
    versao_anterior_id bigint,
    status character varying(20) DEFAULT 'em_elaboracao'::character varying NOT NULL,
    resumo_tecnico text NOT NULL,
    autor_participacao_id bigint NOT NULL,
    validador_participacao_id bigint,
    data_decisao timestamp with time zone,
    motivo_decisao text,
    CONSTRAINT ck_versao_nao_autoref CHECK (((versao_anterior_id IS NULL) OR (versao_anterior_id <> versao_orientacao_id))),
    CONSTRAINT versao_orientacao_numero_versao_check CHECK ((numero_versao >= 1)),
    CONSTRAINT versao_orientacao_status_check CHECK (((status)::text = ANY ((ARRAY['em_elaboracao'::character varying, 'em_analise'::character varying, 'validada'::character varying, 'devolvida'::character varying, 'rejeitada'::character varying, 'superada'::character varying, 'retirada'::character varying])::text[])))
);

ALTER TABLE ONLY core.versao_orientacao FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE versao_orientacao; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.versao_orientacao IS 'Versao tecnica de recomendacao integrada (P04). Validacao e retirada sao exclusivas da Responsavel Tecnica (E04-P05..P07).';


--
-- Name: versao_orientacao_versao_orientacao_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.versao_orientacao ALTER COLUMN versao_orientacao_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.versao_orientacao_versao_orientacao_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: vinculo_acompanhamento; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.vinculo_acompanhamento (
    vinculo_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    vinculo_anterior_id bigint,
    status character varying(25) DEFAULT 'em_admissao'::character varying NOT NULL,
    data_inicio date NOT NULL,
    data_fim date,
    motivo_status text,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_vinculo_datas CHECK (((data_fim IS NULL) OR (data_fim >= data_inicio))),
    CONSTRAINT ck_vinculo_nao_autoref CHECK (((vinculo_anterior_id IS NULL) OR (vinculo_anterior_id <> vinculo_id))),
    CONSTRAINT vinculo_acompanhamento_status_check CHECK (((status)::text = ANY ((ARRAY['em_admissao'::character varying, 'ativo'::character varying, 'suspenso'::character varying, 'recusado'::character varying, 'encerrado'::character varying])::text[])))
);

ALTER TABLE ONLY core.vinculo_acompanhamento FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE vinculo_acompanhamento; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.vinculo_acompanhamento IS 'Vinculo institucional entre organizacao e unidade produtiva (TR-01, E02-P23..P26).';


--
-- Name: vinculo_acompanhamento_vinculo_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.vinculo_acompanhamento ALTER COLUMN vinculo_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.vinculo_acompanhamento_vinculo_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: visita_tecnica; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.visita_tecnica (
    visita_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    codigo character varying(40) NOT NULL,
    motivo text NOT NULL,
    status character varying(25) DEFAULT 'em_programacao'::character varying NOT NULL,
    data_prevista date,
    tecnico_responsavel_id bigint NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT visita_tecnica_status_check CHECK (((status)::text = ANY ((ARRAY['em_programacao'::character varying, 'agendada'::character varying, 'em_realizacao'::character varying, 'aguardando_registro'::character varying, 'encerrada'::character varying, 'cancelada'::character varying])::text[])))
);

ALTER TABLE ONLY core.visita_tecnica FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE visita_tecnica; Type: COMMENT; Schema: core; Owner: -
--

COMMENT ON TABLE core.visita_tecnica IS 'Deslocamento tecnico de acompanhamento com ciclo proprio (P03), podendo ser destino de encaminhamento de P16 (R121).';


--
-- Name: visita_tecnica_visita_id_seq; Type: SEQUENCE; Schema: core; Owner: -
--

ALTER TABLE core.visita_tecnica ALTER COLUMN visita_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME core.visita_tecnica_visita_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: vw_resumo_unidades_vinculos; Type: VIEW; Schema: core; Owner: -
--

CREATE VIEW core.vw_resumo_unidades_vinculos WITH (security_invoker='true') AS
 SELECT o.codigo AS organizacao_codigo,
    o.nome AS organizacao_nome,
    u.unidade_id,
    u.codigo AS unidade_codigo,
    u.nome AS unidade_nome,
    u.municipio,
    u.uf,
    v.status AS status_vinculo,
    v.data_inicio AS vinculo_inicio,
    v.data_fim AS vinculo_fim
   FROM ((core.vinculo_acompanhamento v
     JOIN core.organizacao o ON ((o.organizacao_id = v.organizacao_id)))
     JOIN core.unidade_produtiva u ON ((u.unidade_id = v.unidade_id)));


--
-- Name: avaliacao_agronomica_atividade; Type: TABLE; Schema: p06_operacao; Owner: -
--

CREATE TABLE p06_operacao.avaliacao_agronomica_atividade (
    avaliacao_agronomica_id bigint NOT NULL,
    atividade_id bigint NOT NULL
);


--
-- Name: avaliacao_agronomica_posterior; Type: TABLE; Schema: p06_operacao; Owner: -
--

CREATE TABLE p06_operacao.avaliacao_agronomica_posterior (
    avaliacao_agronomica_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    area_id bigint,
    data_avaliacao date NOT NULL,
    metodo_avaliacao character varying(120) NOT NULL,
    resultado_observado text NOT NULL,
    efeito_classificacao character varying(25) NOT NULL,
    responsavel_id bigint NOT NULL,
    registrado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT avaliacao_agronomica_posterior_efeito_classificacao_check CHECK (((efeito_classificacao)::text = ANY ((ARRAY['favoravel'::character varying, 'parcial'::character varying, 'desfavoravel'::character varying, 'inconclusivo'::character varying])::text[])))
);

ALTER TABLE ONLY p06_operacao.avaliacao_agronomica_posterior FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE avaliacao_agronomica_posterior; Type: COMMENT; Schema: p06_operacao; Owner: -
--

COMMENT ON TABLE p06_operacao.avaliacao_agronomica_posterior IS 'Observacao posterior de efeito agronomico, separada da conclusao operacional da atividade (RN-P06-06, DN-P06-09).';


--
-- Name: avaliacao_agronomica_posterior_avaliacao_agronomica_id_seq; Type: SEQUENCE; Schema: p06_operacao; Owner: -
--

ALTER TABLE p06_operacao.avaliacao_agronomica_posterior ALTER COLUMN avaliacao_agronomica_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p06_operacao.avaliacao_agronomica_posterior_avaliacao_agronomica_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: conferencia_execucao; Type: TABLE; Schema: p06_operacao; Owner: -
--

CREATE TABLE p06_operacao.conferencia_execucao (
    conferencia_id bigint NOT NULL,
    atividade_id bigint NOT NULL,
    registro_execucao_id bigint NOT NULL,
    conferente_id bigint NOT NULL,
    data_conferencia timestamp with time zone DEFAULT now() NOT NULL,
    criterio_aplicado text NOT NULL,
    resultado character varying(30) NOT NULL,
    fundamento_decisao text NOT NULL,
    parecer_rt_participacao_id bigint,
    parecer_rt_texto text,
    CONSTRAINT conferencia_execucao_resultado_check CHECK (((resultado)::text = ANY ((ARRAY['aguardando_complemento'::character varying, 'devolvida_retrabalho'::character varying, 'concluida'::character varying])::text[])))
);

ALTER TABLE ONLY p06_operacao.conferencia_execucao FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE conferencia_execucao; Type: COMMENT; Schema: p06_operacao; Owner: -
--

COMMENT ON TABLE p06_operacao.conferencia_execucao IS 'Julgamento tecnico sobre termino informado. Separa complemento documental, retrabalho fisico e conclusao (RN-P06-02, RN-P06-03, DN-P06-04).';


--
-- Name: conferencia_execucao_conferencia_id_seq; Type: SEQUENCE; Schema: p06_operacao; Owner: -
--

ALTER TABLE p06_operacao.conferencia_execucao ALTER COLUMN conferencia_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p06_operacao.conferencia_execucao_conferencia_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: evidencia_execucao; Type: TABLE; Schema: p06_operacao; Owner: -
--

CREATE TABLE p06_operacao.evidencia_execucao (
    registro_execucao_id bigint NOT NULL,
    evidencia_id bigint NOT NULL,
    finalidade character varying(120) NOT NULL
);


--
-- Name: TABLE evidencia_execucao; Type: COMMENT; Schema: p06_operacao; Owner: -
--

COMMENT ON TABLE p06_operacao.evidencia_execucao IS 'Relacao N:N entre registros de execucao e evidencias comprobatórias (DN-P06-06).';


--
-- Name: execucao_participante; Type: TABLE; Schema: p06_operacao; Owner: -
--

CREATE TABLE p06_operacao.execucao_participante (
    registro_execucao_id bigint NOT NULL,
    participacao_id bigint NOT NULL,
    funcao_no_periodo character varying(60) NOT NULL
);


--
-- Name: TABLE execucao_participante; Type: COMMENT; Schema: p06_operacao; Owner: -
--

COMMENT ON TABLE p06_operacao.execucao_participante IS 'Executores que atuaram efetivamente em cada periodo de execucao (DN-P06-01).';


--
-- Name: liberacao_atividade; Type: TABLE; Schema: p06_operacao; Owner: -
--

CREATE TABLE p06_operacao.liberacao_atividade (
    liberacao_id bigint NOT NULL,
    atividade_id bigint NOT NULL,
    versao_orientacao_id bigint,
    numero_liberacao integer NOT NULL,
    confirmacao_tecnica_ok boolean NOT NULL,
    tecnico_verificador_id bigint NOT NULL,
    data_confirmacao_tecnica timestamp with time zone NOT NULL,
    confirmacao_operacional_ok boolean NOT NULL,
    gestor_liberador_id bigint NOT NULL,
    data_liberacao timestamp with time zone DEFAULT now() NOT NULL,
    observacoes text,
    vigente boolean DEFAULT true NOT NULL,
    CONSTRAINT ck_dupla_confirmacao CHECK (((confirmacao_tecnica_ok = true) AND (confirmacao_operacional_ok = true))),
    CONSTRAINT liberacao_atividade_numero_liberacao_check CHECK ((numero_liberacao >= 1))
);

ALTER TABLE ONLY p06_operacao.liberacao_atividade FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE liberacao_atividade; Type: COMMENT; Schema: p06_operacao; Owner: -
--

COMMENT ON TABLE p06_operacao.liberacao_atividade IS 'Autorizacao formal de inicio ou retomada da atividade, exigindo confirmacao tecnica e operacional (RN-P06-01, E02-P11).';


--
-- Name: liberacao_atividade_liberacao_id_seq; Type: SEQUENCE; Schema: p06_operacao; Owner: -
--

ALTER TABLE p06_operacao.liberacao_atividade ALTER COLUMN liberacao_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p06_operacao.liberacao_atividade_liberacao_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: registro_execucao; Type: TABLE; Schema: p06_operacao; Owner: -
--

CREATE TABLE p06_operacao.registro_execucao (
    registro_execucao_id bigint NOT NULL,
    atividade_id bigint NOT NULL,
    liberacao_id bigint NOT NULL,
    versao_orientacao_usada_id bigint,
    tipo_execucao character varying(20) NOT NULL,
    motivo_retrabalho text,
    inicio_real timestamp with time zone NOT NULL,
    fim_real timestamp with time zone,
    termino_informado boolean DEFAULT false NOT NULL,
    data_termino_informado timestamp with time zone,
    descricao_realizado text NOT NULL,
    quantidade_realizada numeric(12,2),
    unidade_medida character varying(30),
    executor_principal_id bigint NOT NULL,
    registrador_id bigint NOT NULL,
    informante_pessoa_id bigint,
    registrado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_exec_datas CHECK (((fim_real IS NULL) OR (fim_real >= inicio_real))),
    CONSTRAINT ck_exec_qtd_unidade CHECK (((quantidade_realizada IS NULL) OR (unidade_medida IS NOT NULL))),
    CONSTRAINT ck_exec_retrabalho_motivo CHECK ((((tipo_execucao)::text = 'servico_novo'::text) OR (motivo_retrabalho IS NOT NULL))),
    CONSTRAINT ck_exec_termino_data CHECK (((termino_informado = false) OR (data_termino_informado IS NOT NULL))),
    CONSTRAINT registro_execucao_quantidade_realizada_check CHECK (((quantidade_realizada IS NULL) OR (quantidade_realizada >= (0)::numeric))),
    CONSTRAINT registro_execucao_tipo_execucao_check CHECK (((tipo_execucao)::text = ANY ((ARRAY['servico_novo'::character varying, 'retrabalho'::character varying])::text[])))
);

ALTER TABLE ONLY p06_operacao.registro_execucao FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE registro_execucao; Type: COMMENT; Schema: p06_operacao; Owner: -
--

COMMENT ON TABLE p06_operacao.registro_execucao IS 'Periodo real de execucao da atividade. Preserva historico de passagens, retrabalhos e versao tecnica usada (DN-P06-02, DN-P06-07, DN-P06-08).';


--
-- Name: registro_execucao_registro_execucao_id_seq; Type: SEQUENCE; Schema: p06_operacao; Owner: -
--

ALTER TABLE p06_operacao.registro_execucao ALTER COLUMN registro_execucao_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p06_operacao.registro_execucao_registro_execucao_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: suspensao_atividade; Type: TABLE; Schema: p06_operacao; Owner: -
--

CREATE TABLE p06_operacao.suspensao_atividade (
    suspensao_id bigint NOT NULL,
    atividade_id bigint NOT NULL,
    registro_execucao_id bigint,
    ocorrencia_id bigint,
    momento_suspensao timestamp with time zone NOT NULL,
    motivo text NOT NULL,
    realizado_parcial text NOT NULL,
    envolve_risco boolean DEFAULT false NOT NULL,
    autor_participacao_id bigint NOT NULL,
    justificativa_sem_ocorrencia text,
    registrado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_suspensao_ocorrencia_ou_just CHECK (((ocorrencia_id IS NOT NULL) OR (justificativa_sem_ocorrencia IS NOT NULL)))
);

ALTER TABLE ONLY p06_operacao.suspensao_atividade FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE suspensao_atividade; Type: COMMENT; Schema: p06_operacao; Owner: -
--

COMMENT ON TABLE p06_operacao.suspensao_atividade IS 'Interrupcao de atividade preservando realizado parcial, motivo e ocorrencia pertinente quando ha risco (RN-P06-04, DN-P06-03).';


--
-- Name: suspensao_atividade_suspensao_id_seq; Type: SEQUENCE; Schema: p06_operacao; Owner: -
--

ALTER TABLE p06_operacao.suspensao_atividade ALTER COLUMN suspensao_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p06_operacao.suspensao_atividade_suspensao_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: vw_atividades_execucao_conferencia; Type: VIEW; Schema: p06_operacao; Owner: -
--

CREATE VIEW p06_operacao.vw_atividades_execucao_conferencia WITH (security_invoker='true') AS
 SELECT a.atividade_id,
    a.codigo AS atividade_codigo,
    u.nome AS unidade_nome,
    ar.nome AS area_nome,
    a.tipo_atividade,
    a.status AS status_atividade,
    a.quantidade_prevista,
    a.unidade_medida,
    count(DISTINCT re.registro_execucao_id) AS total_execucoes,
    count(DISTINCT ce.conferencia_id) AS total_conferencias,
    max(ce.data_conferencia) AS ultima_conferencia
   FROM ((((core.atividade_manejo a
     JOIN core.unidade_produtiva u ON ((u.unidade_id = a.unidade_id)))
     LEFT JOIN core.area_manejo ar ON ((ar.area_id = a.area_id)))
     LEFT JOIN p06_operacao.registro_execucao re ON ((re.atividade_id = a.atividade_id)))
     LEFT JOIN p06_operacao.conferencia_execucao ce ON ((ce.atividade_id = a.atividade_id)))
  GROUP BY a.atividade_id, a.codigo, u.nome, ar.nome, a.tipo_atividade, a.status, a.quantidade_prevista, a.unidade_medida;


--
-- Name: conferencia_recebimento; Type: TABLE; Schema: p12_mudas; Owner: -
--

CREATE TABLE p12_mudas.conferencia_recebimento (
    conferencia_recebimento_id bigint NOT NULL,
    entrega_id bigint NOT NULL,
    item_entrega_id bigint NOT NULL,
    conferente_id bigint NOT NULL,
    data_conferencia timestamp with time zone DEFAULT now() NOT NULL,
    documentacao_suficiente boolean NOT NULL,
    resultado character varying(30) NOT NULL,
    descricao_divergencia text,
    esclarecimento_fornecedor text,
    ocorrencia_id bigint,
    proposta_substituicao boolean DEFAULT false NOT NULL,
    decisao_rt_substituicao character varying(20),
    rt_participacao_id bigint,
    parecer_rt text,
    CONSTRAINT ck_conf_mudas_divergencia CHECK ((((resultado)::text <> 'divergente'::text) OR (descricao_divergencia IS NOT NULL))),
    CONSTRAINT conferencia_recebimento_decisao_rt_substituicao_check CHECK (((decisao_rt_substituicao IS NULL) OR ((decisao_rt_substituicao)::text = ANY ((ARRAY['aprovada'::character varying, 'recusada'::character varying, 'pendente'::character varying])::text[])))),
    CONSTRAINT conferencia_recebimento_resultado_check CHECK (((resultado)::text = ANY ((ARRAY['conforme'::character varying, 'divergente'::character varying, 'pendente_documento'::character varying, 'bloqueado'::character varying])::text[])))
);

ALTER TABLE ONLY p12_mudas.conferencia_recebimento FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE conferencia_recebimento; Type: COMMENT; Schema: p12_mudas; Owner: -
--

COMMENT ON TABLE p12_mudas.conferencia_recebimento IS 'Verificacao tecnica de recebimento. Divergencia gera ocorrencia independente; substituicao exige decisao da Responsavel Tecnica (RN-P12-02..04).';


--
-- Name: conferencia_recebimento_conferencia_recebimento_id_seq; Type: SEQUENCE; Schema: p12_mudas; Owner: -
--

ALTER TABLE p12_mudas.conferencia_recebimento ALTER COLUMN conferencia_recebimento_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p12_mudas.conferencia_recebimento_conferencia_recebimento_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: entrega_mudas; Type: TABLE; Schema: p12_mudas; Owner: -
--

CREATE TABLE p12_mudas.entrega_mudas (
    entrega_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    fornecedor_id bigint NOT NULL,
    codigo_entrega character varying(40) NOT NULL,
    data_chegada date NOT NULL,
    recebedor_id bigint NOT NULL,
    observacoes_chegada text,
    registrado_em timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY p12_mudas.entrega_mudas FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE entrega_mudas; Type: COMMENT; Schema: p12_mudas; Owner: -
--

COMMENT ON TABLE p12_mudas.entrega_mudas IS 'Chegada fisica de mudas em data e unidade determinadas. Entregas em dias diferentes sao registros distintos (DN-P12-03).';


--
-- Name: entrega_mudas_entrega_id_seq; Type: SEQUENCE; Schema: p12_mudas; Owner: -
--

ALTER TABLE p12_mudas.entrega_mudas ALTER COLUMN entrega_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p12_mudas.entrega_mudas_entrega_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: fornecedor; Type: TABLE; Schema: p12_mudas; Owner: -
--

CREATE TABLE p12_mudas.fornecedor (
    fornecedor_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    nome_viveiro character varying(150) NOT NULL,
    contato_pessoa_id bigint,
    municipio character varying(100),
    uf character(2),
    ativo boolean DEFAULT true NOT NULL,
    CONSTRAINT fornecedor_uf_check CHECK (((uf IS NULL) OR (uf ~ '^[A-Z]{2}$'::text)))
);

ALTER TABLE ONLY p12_mudas.fornecedor FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE fornecedor; Type: COMMENT; Schema: p12_mudas; Owner: -
--

COMMENT ON TABLE p12_mudas.fornecedor IS 'Viveiro fornecedor externo de mudas florestais. Nao abrange compra, pagamento ou estoque comercial (RN-P12-05).';


--
-- Name: fornecedor_fornecedor_id_seq; Type: SEQUENCE; Schema: p12_mudas; Owner: -
--

ALTER TABLE p12_mudas.fornecedor ALTER COLUMN fornecedor_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p12_mudas.fornecedor_fornecedor_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: item_entrega; Type: TABLE; Schema: p12_mudas; Owner: -
--

CREATE TABLE p12_mudas.item_entrega (
    item_entrega_id bigint NOT NULL,
    entrega_id bigint NOT NULL,
    lote_mudas_id bigint,
    especie_declarada character varying(120) NOT NULL,
    quantidade_declarada integer NOT NULL,
    quantidade_conferida_disponivel integer,
    condicao_observada text NOT NULL,
    lacunas_identificadas text,
    situacao_conferencia character varying(30) DEFAULT 'pendente'::character varying NOT NULL,
    CONSTRAINT item_entrega_quantidade_conferida_disponivel_check CHECK (((quantidade_conferida_disponivel IS NULL) OR (quantidade_conferida_disponivel >= 0))),
    CONSTRAINT item_entrega_quantidade_declarada_check CHECK ((quantidade_declarada >= 0)),
    CONSTRAINT item_entrega_situacao_conferencia_check CHECK (((situacao_conferencia)::text = ANY ((ARRAY['pendente'::character varying, 'conforme'::character varying, 'divergente'::character varying, 'parcialmente_identificado'::character varying, 'bloqueado'::character varying, 'substituicao_aprovada'::character varying])::text[])))
);

ALTER TABLE ONLY p12_mudas.item_entrega FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE item_entrega; Type: COMMENT; Schema: p12_mudas; Owner: -
--

COMMENT ON TABLE p12_mudas.item_entrega IS 'Parcela identificada de material recebido. Separa declaracao do fornecedor da quantidade conferida como disponivel (RN-P12-01, DN-P12-05).';


--
-- Name: item_entrega_documento; Type: TABLE; Schema: p12_mudas; Owner: -
--

CREATE TABLE p12_mudas.item_entrega_documento (
    item_entrega_id bigint NOT NULL,
    registro_origem_id bigint NOT NULL
);


--
-- Name: item_entrega_item_entrega_id_seq; Type: SEQUENCE; Schema: p12_mudas; Owner: -
--

ALTER TABLE p12_mudas.item_entrega ALTER COLUMN item_entrega_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p12_mudas.item_entrega_item_entrega_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: lote_mudas; Type: TABLE; Schema: p12_mudas; Owner: -
--

CREATE TABLE p12_mudas.lote_mudas (
    lote_mudas_id bigint NOT NULL,
    fornecedor_id bigint NOT NULL,
    codigo_lote_fornecedor character varying(60) NOT NULL,
    especie_declarada character varying(120) NOT NULL,
    procedencia_declarada text NOT NULL,
    observacao_origem text
);


--
-- Name: TABLE lote_mudas; Type: COMMENT; Schema: p12_mudas; Owner: -
--

COMMENT ON TABLE p12_mudas.lote_mudas IS 'Lote identificado pela combinacao unica de fornecedor e codigo de lote (DN-P12-06).';


--
-- Name: lote_mudas_lote_mudas_id_seq; Type: SEQUENCE; Schema: p12_mudas; Owner: -
--

ALTER TABLE p12_mudas.lote_mudas ALTER COLUMN lote_mudas_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p12_mudas.lote_mudas_lote_mudas_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: registro_origem; Type: TABLE; Schema: p12_mudas; Owner: -
--

CREATE TABLE p12_mudas.registro_origem (
    registro_origem_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    lote_mudas_id bigint,
    tipo_documento character varying(60) NOT NULL,
    codigo_documento character varying(60),
    emissor character varying(150) NOT NULL,
    data_emissao date,
    referencia_conteudo text NOT NULL,
    informante_pessoa_id bigint,
    registrador_id bigint NOT NULL,
    registrado_em timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: TABLE registro_origem; Type: COMMENT; Schema: p12_mudas; Owner: -
--

COMMENT ON TABLE p12_mudas.registro_origem IS 'Documento ou declaracao de procedencia das mudas. Opcional na chegada; ausencia gera pendencia (DN-P12-02).';


--
-- Name: registro_origem_registro_origem_id_seq; Type: SEQUENCE; Schema: p12_mudas; Owner: -
--

ALTER TABLE p12_mudas.registro_origem ALTER COLUMN registro_origem_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p12_mudas.registro_origem_registro_origem_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: uso_muda_atividade; Type: TABLE; Schema: p12_mudas; Owner: -
--

CREATE TABLE p12_mudas.uso_muda_atividade (
    uso_muda_id bigint NOT NULL,
    item_entrega_id bigint NOT NULL,
    atividade_id bigint NOT NULL,
    registro_execucao_id bigint,
    area_id bigint NOT NULL,
    quantidade_utilizada integer NOT NULL,
    unidade_medida character varying(20) DEFAULT 'mudas'::character varying NOT NULL,
    data_aplicacao date NOT NULL,
    registrador_id bigint NOT NULL,
    registrado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT uso_muda_atividade_quantidade_utilizada_check CHECK ((quantidade_utilizada > 0))
);

ALTER TABLE ONLY p12_mudas.uso_muda_atividade FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE uso_muda_atividade; Type: COMMENT; Schema: p12_mudas; Owner: -
--

COMMENT ON TABLE p12_mudas.uso_muda_atividade IS 'Registro de aplicacao efetiva de mudas conferidas em atividade de campo (DN-P12-04, DN-P12-06).';


--
-- Name: uso_muda_atividade_uso_muda_id_seq; Type: SEQUENCE; Schema: p12_mudas; Owner: -
--

ALTER TABLE p12_mudas.uso_muda_atividade ALTER COLUMN uso_muda_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p12_mudas.uso_muda_atividade_uso_muda_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: vw_saldo_uso_mudas_conferidas; Type: VIEW; Schema: p12_mudas; Owner: -
--

CREATE VIEW p12_mudas.vw_saldo_uso_mudas_conferidas WITH (security_invoker='true') AS
 SELECT e.codigo_entrega,
    e.data_chegada,
    u.nome AS unidade_nome,
    f.nome_viveiro AS fornecedor_nome,
    COALESCE(l.codigo_lote_fornecedor, 'NAO_IDENTIFICADO'::character varying) AS codigo_lote,
    ie.item_entrega_id,
    ie.especie_declarada,
    ie.quantidade_declarada,
    ie.quantidade_conferida_disponivel,
    ie.situacao_conferencia,
    COALESCE(sum(um.quantidade_utilizada), (0)::bigint) AS total_utilizado_campo,
        CASE
            WHEN (ie.quantidade_conferida_disponivel IS NULL) THEN NULL::bigint
            ELSE (ie.quantidade_conferida_disponivel - COALESCE(sum(um.quantidade_utilizada), (0)::bigint))
        END AS saldo_conferido_nao_aplicado
   FROM (((((p12_mudas.item_entrega ie
     JOIN p12_mudas.entrega_mudas e ON ((e.entrega_id = ie.entrega_id)))
     JOIN core.unidade_produtiva u ON ((u.unidade_id = e.unidade_id)))
     JOIN p12_mudas.fornecedor f ON ((f.fornecedor_id = e.fornecedor_id)))
     LEFT JOIN p12_mudas.lote_mudas l ON ((l.lote_mudas_id = ie.lote_mudas_id)))
     LEFT JOIN p12_mudas.uso_muda_atividade um ON ((um.item_entrega_id = ie.item_entrega_id)))
  GROUP BY e.codigo_entrega, e.data_chegada, u.nome, f.nome_viveiro, l.codigo_lote_fornecedor, ie.item_entrega_id, ie.especie_declarada, ie.quantidade_declarada, ie.quantidade_conferida_disponivel, ie.situacao_conferencia;


--
-- Name: incorporacao_parecer; Type: TABLE; Schema: p14_veterinario; Owner: -
--

CREATE TABLE p14_veterinario.incorporacao_parecer (
    incorporacao_id bigint NOT NULL,
    manifestacao_id bigint NOT NULL,
    versao_orientacao_id bigint,
    atividade_id bigint,
    incorporado_por_id bigint NOT NULL,
    data_incorporacao timestamp with time zone DEFAULT now() NOT NULL,
    fundamento_uso text NOT NULL,
    CONSTRAINT ck_incorp_alvo CHECK (((versao_orientacao_id IS NOT NULL) OR (atividade_id IS NOT NULL)))
);

ALTER TABLE ONLY p14_veterinario.incorporacao_parecer FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE incorporacao_parecer; Type: COMMENT; Schema: p14_veterinario; Owner: -
--

COMMENT ON TABLE p14_veterinario.incorporacao_parecer IS 'Rastreabilidade da incorporacao do parecer na orientacao integrada (P04) ou atividade de manejo (P06), sem substituir decisao de Camila ou Helena (RN-P14-04).';


--
-- Name: incorporacao_parecer_incorporacao_id_seq; Type: SEQUENCE; Schema: p14_veterinario; Owner: -
--

ALTER TABLE p14_veterinario.incorporacao_parecer ALTER COLUMN incorporacao_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p14_veterinario.incorporacao_parecer_incorporacao_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: manifestacao_parecer; Type: TABLE; Schema: p14_veterinario; Owner: -
--

CREATE TABLE p14_veterinario.manifestacao_parecer (
    manifestacao_id bigint NOT NULL,
    parecer_id bigint NOT NULL,
    numero_emissao integer NOT NULL,
    manifestacao_anterior_id bigint,
    data_emissao_profissional date NOT NULL,
    data_registro timestamp with time zone DEFAULT now() NOT NULL,
    registrador_id bigint NOT NULL,
    conclusao text NOT NULL,
    limites_parecer text NOT NULL,
    trecho_fundamento text NOT NULL,
    motivo_retificacao text,
    vigente boolean DEFAULT true NOT NULL,
    CONSTRAINT ck_manif_motivo_retif CHECK (((manifestacao_anterior_id IS NULL) OR (motivo_retificacao IS NOT NULL))),
    CONSTRAINT ck_manif_nao_autoref CHECK (((manifestacao_anterior_id IS NULL) OR (manifestacao_anterior_id <> manifestacao_id))),
    CONSTRAINT manifestacao_parecer_numero_emissao_check CHECK ((numero_emissao >= 1))
);

ALTER TABLE ONLY p14_veterinario.manifestacao_parecer FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE manifestacao_parecer; Type: COMMENT; Schema: p14_veterinario; Owner: -
--

COMMENT ON TABLE p14_veterinario.manifestacao_parecer IS 'Emissoes imutaveis e retificacoes encadeadas do parecer, separando autora externa de registrador interno (RN-P14-03, DD-P14).';


--
-- Name: manifestacao_parecer_manifestacao_id_seq; Type: SEQUENCE; Schema: p14_veterinario; Owner: -
--

ALTER TABLE p14_veterinario.manifestacao_parecer ALTER COLUMN manifestacao_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p14_veterinario.manifestacao_parecer_manifestacao_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: parecer_solicitacao_vinculo; Type: TABLE; Schema: p14_veterinario; Owner: -
--

CREATE TABLE p14_veterinario.parecer_solicitacao_vinculo (
    parecer_id bigint NOT NULL,
    solicitacao_parecer_id bigint NOT NULL
);


--
-- Name: parecer_veterinario; Type: TABLE; Schema: p14_veterinario; Owner: -
--

CREATE TABLE p14_veterinario.parecer_veterinario (
    parecer_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    codigo character varying(40) NOT NULL,
    autora_profissional_id bigint NOT NULL,
    escopo_analise text NOT NULL,
    referencia_documento_externo text,
    criado_em timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY p14_veterinario.parecer_veterinario FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE parecer_veterinario; Type: COMMENT; Schema: p14_veterinario; Owner: -
--

COMMENT ON TABLE p14_veterinario.parecer_veterinario IS 'Manifestacao profissional externa vinculada ao acompanhamento. Nao mantem prontuario clinico completo (RN-P14-05).';


--
-- Name: parecer_veterinario_parecer_id_seq; Type: SEQUENCE; Schema: p14_veterinario; Owner: -
--

ALTER TABLE p14_veterinario.parecer_veterinario ALTER COLUMN parecer_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p14_veterinario.parecer_veterinario_parecer_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: restricao_veterinaria; Type: TABLE; Schema: p14_veterinario; Owner: -
--

CREATE TABLE p14_veterinario.restricao_veterinaria (
    restricao_id bigint NOT NULL,
    manifestacao_id bigint NOT NULL,
    lote_animal_id bigint NOT NULL,
    descricao_restricao text NOT NULL,
    data_inicio_vigencia date NOT NULL,
    data_fim_prevista date,
    condicao_cessacao text,
    status character varying(15) DEFAULT 'vigente'::character varying NOT NULL,
    data_cessacao date,
    fundamento_cessacao text,
    confirmado_por_profissional_id bigint,
    registrador_cessacao_id bigint,
    CONSTRAINT ck_restricao_cessacao_formal CHECK ((((status)::text = 'vigente'::text) OR ((data_cessacao IS NOT NULL) AND (fundamento_cessacao IS NOT NULL) AND (confirmado_por_profissional_id IS NOT NULL) AND (registrador_cessacao_id IS NOT NULL)))),
    CONSTRAINT ck_restricao_datas CHECK (((data_fim_prevista IS NULL) OR (data_fim_prevista >= data_inicio_vigencia))),
    CONSTRAINT ck_restricao_termino_ou_cond CHECK (((data_fim_prevista IS NOT NULL) OR (condicao_cessacao IS NOT NULL))),
    CONSTRAINT restricao_veterinaria_status_check CHECK (((status)::text = ANY ((ARRAY['vigente'::character varying, 'cessada'::character varying])::text[])))
);

ALTER TABLE ONLY p14_veterinario.restricao_veterinaria FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE restricao_veterinaria; Type: COMMENT; Schema: p14_veterinario; Owner: -
--

COMMENT ON TABLE p14_veterinario.restricao_veterinaria IS 'Restricao profissional vigente sobre lote animal. Nao cessa automaticamente pelo tempo; exige confirmacao formal registrada (DN-P14-02, DN-P14-05).';


--
-- Name: restricao_veterinaria_restricao_id_seq; Type: SEQUENCE; Schema: p14_veterinario; Owner: -
--

ALTER TABLE p14_veterinario.restricao_veterinaria ALTER COLUMN restricao_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p14_veterinario.restricao_veterinaria_restricao_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: solicitacao_parecer; Type: TABLE; Schema: p14_veterinario; Owner: -
--

CREATE TABLE p14_veterinario.solicitacao_parecer (
    solicitacao_parecer_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    codigo character varying(40) NOT NULL,
    solicitante_id bigint NOT NULL,
    contexto_questao text NOT NULL,
    informacao_requerida text NOT NULL,
    periodo_interesse_inicio date,
    periodo_interesse_fim date,
    canal_externo_contato character varying(80) NOT NULL,
    status character varying(20) DEFAULT 'registrada'::character varying NOT NULL,
    criado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_sol_par_periodo CHECK (((periodo_interesse_fim IS NULL) OR (periodo_interesse_inicio IS NULL) OR (periodo_interesse_fim >= periodo_interesse_inicio))),
    CONSTRAINT solicitacao_parecer_status_check CHECK (((status)::text = ANY ((ARRAY['registrada'::character varying, 'respondida'::character varying, 'encerrada'::character varying])::text[])))
);

ALTER TABLE ONLY p14_veterinario.solicitacao_parecer FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE solicitacao_parecer; Type: COMMENT; Schema: p14_veterinario; Owner: -
--

COMMENT ON TABLE p14_veterinario.solicitacao_parecer IS 'Demanda registrada no acompanhamento para esclarecimento veterinario externo (DD-P14, DN-P14-01).';


--
-- Name: solicitacao_parecer_alvo; Type: TABLE; Schema: p14_veterinario; Owner: -
--

CREATE TABLE p14_veterinario.solicitacao_parecer_alvo (
    alvo_id bigint NOT NULL,
    solicitacao_parecer_id bigint NOT NULL,
    lote_animal_id bigint,
    ocorrencia_id bigint,
    CONSTRAINT ck_alvo_lote_ou_ocorrencia CHECK (((lote_animal_id IS NOT NULL) OR (ocorrencia_id IS NOT NULL)))
);


--
-- Name: solicitacao_parecer_alvo_alvo_id_seq; Type: SEQUENCE; Schema: p14_veterinario; Owner: -
--

ALTER TABLE p14_veterinario.solicitacao_parecer_alvo ALTER COLUMN alvo_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p14_veterinario.solicitacao_parecer_alvo_alvo_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: solicitacao_parecer_solicitacao_parecer_id_seq; Type: SEQUENCE; Schema: p14_veterinario; Owner: -
--

ALTER TABLE p14_veterinario.solicitacao_parecer ALTER COLUMN solicitacao_parecer_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p14_veterinario.solicitacao_parecer_solicitacao_parecer_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: vw_restricoes_veterinarias_vigentes; Type: VIEW; Schema: p14_veterinario; Owner: -
--

CREATE VIEW p14_veterinario.vw_restricoes_veterinarias_vigentes WITH (security_invoker='true') AS
 SELECT rv.restricao_id,
    pv.codigo AS parecer_codigo,
    mp.numero_emissao,
    p_aut.nome_completo AS autora_profissional,
    p_aut.registro_profissional,
    u.nome AS unidade_nome,
    la.codigo_lote,
    la.categoria AS categoria_lote,
    rv.descricao_restricao,
    rv.data_inicio_vigencia,
    rv.data_fim_prevista,
    rv.condicao_cessacao,
    rv.status
   FROM (((((p14_veterinario.restricao_veterinaria rv
     JOIN p14_veterinario.manifestacao_parecer mp ON ((mp.manifestacao_id = rv.manifestacao_id)))
     JOIN p14_veterinario.parecer_veterinario pv ON ((pv.parecer_id = mp.parecer_id)))
     JOIN core.pessoa p_aut ON ((p_aut.pessoa_id = pv.autora_profissional_id)))
     JOIN core.lote_animal la ON ((la.lote_animal_id = rv.lote_animal_id)))
     JOIN core.unidade_produtiva u ON ((u.unidade_id = la.unidade_id)))
  WHERE ((rv.status)::text = 'vigente'::text);


--
-- Name: complemento_solicitacao; Type: TABLE; Schema: p16_solicitacoes; Owner: -
--

CREATE TABLE p16_solicitacoes.complemento_solicitacao (
    complemento_id bigint NOT NULL,
    solicitacao_id bigint NOT NULL,
    tipo character varying(15) NOT NULL,
    autor_pessoa_id bigint NOT NULL,
    registrador_id bigint NOT NULL,
    conteudo text NOT NULL,
    evidencia_id bigint,
    registrado_em timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT complemento_solicitacao_tipo_check CHECK (((tipo)::text = ANY ((ARRAY['pedido'::character varying, 'resposta'::character varying])::text[])))
);

ALTER TABLE ONLY p16_solicitacoes.complemento_solicitacao FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE complemento_solicitacao; Type: COMMENT; Schema: p16_solicitacoes; Owner: -
--

COMMENT ON TABLE p16_solicitacoes.complemento_solicitacao IS 'Pedidos e respostas de esclarecimento para demandas incompletas, sem inventar diagnostico (RN-P16-02).';


--
-- Name: complemento_solicitacao_complemento_id_seq; Type: SEQUENCE; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE p16_solicitacoes.complemento_solicitacao ALTER COLUMN complemento_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p16_solicitacoes.complemento_solicitacao_complemento_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: decisao_atendimento; Type: TABLE; Schema: p16_solicitacoes; Owner: -
--

CREATE TABLE p16_solicitacoes.decisao_atendimento (
    decisao_id bigint NOT NULL,
    solicitacao_id bigint NOT NULL,
    gestor_decisor_id bigint NOT NULL,
    tipo_decisao character varying(25) NOT NULL,
    prioridade_atribuida character varying(20),
    vinculo_verificado_id bigint,
    justificativa text NOT NULL,
    data_decisao timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT decisao_atendimento_prioridade_atribuida_check CHECK (((prioridade_atribuida IS NULL) OR ((prioridade_atribuida)::text = ANY ((ARRAY['baixa'::character varying, 'media'::character varying, 'alta'::character varying, 'critica'::character varying])::text[])))),
    CONSTRAINT decisao_atendimento_tipo_decisao_check CHECK (((tipo_decisao)::text = ANY ((ARRAY['aceita_encaminhamento'::character varying, 'recusada'::character varying, 'duplicada'::character varying, 'cancelada_solicitante'::character varying])::text[])))
);

ALTER TABLE ONLY p16_solicitacoes.decisao_atendimento FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE decisao_atendimento; Type: COMMENT; Schema: p16_solicitacoes; Owner: -
--

COMMENT ON TABLE p16_solicitacoes.decisao_atendimento IS 'Decisao institucional de aceite, recusa, duplicidade ou cancelamento, atribuida a gestao (R119, E02-P31..P32).';


--
-- Name: decisao_atendimento_decisao_id_seq; Type: SEQUENCE; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE p16_solicitacoes.decisao_atendimento ALTER COLUMN decisao_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p16_solicitacoes.decisao_atendimento_decisao_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: encaminhamento_atendimento; Type: TABLE; Schema: p16_solicitacoes; Owner: -
--

CREATE TABLE p16_solicitacoes.encaminhamento_atendimento (
    encaminhamento_id bigint NOT NULL,
    decisao_id bigint NOT NULL,
    solicitacao_id bigint NOT NULL,
    tipo_destino character varying(25) NOT NULL,
    descricao text NOT NULL,
    responsavel_principal_id bigint NOT NULL,
    visita_id bigint,
    ocorrencia_id bigint,
    atividade_id bigint,
    versao_orientacao_id bigint,
    data_encaminhamento timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT encaminhamento_atendimento_tipo_destino_check CHECK (((tipo_destino)::text = ANY ((ARRAY['visita_tecnica'::character varying, 'ocorrencia_campo'::character varying, 'atividade_manejo'::character varying, 'orientacao_tecnica'::character varying, 'coleta_complementar'::character varying, 'outro'::character varying])::text[])))
);

ALTER TABLE ONLY p16_solicitacoes.encaminhamento_atendimento FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE encaminhamento_atendimento; Type: COMMENT; Schema: p16_solicitacoes; Owner: -
--

COMMENT ON TABLE p16_solicitacoes.encaminhamento_atendimento IS 'Destino operacional registrado apos aceite da solicitacao. Permite N encaminhamentos por solicitacao e 1 atendimento atendendo N solicitacoes (DN-P16-02).';


--
-- Name: encaminhamento_atendimento_encaminhamento_id_seq; Type: SEQUENCE; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE p16_solicitacoes.encaminhamento_atendimento ALTER COLUMN encaminhamento_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p16_solicitacoes.encaminhamento_atendimento_encaminhamento_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: providencia_protetiva_urgente; Type: TABLE; Schema: p16_solicitacoes; Owner: -
--

CREATE TABLE p16_solicitacoes.providencia_protetiva_urgente (
    providencia_id bigint NOT NULL,
    solicitacao_id bigint NOT NULL,
    area_id bigint,
    fato_ocorrido text NOT NULL,
    momento_fato timestamp with time zone NOT NULL,
    momento_registro timestamp with time zone DEFAULT now() NOT NULL,
    motivo_urgencia text NOT NULL,
    autorizacao_previa_ref text NOT NULL,
    realizado text NOT NULL,
    responsavel_id bigint NOT NULL,
    evidencia_id bigint,
    justificativa_ausencia_evidencia text,
    CONSTRAINT ck_prov_evidencia_ou_just CHECK (((evidencia_id IS NOT NULL) OR (justificativa_ausencia_evidencia IS NOT NULL)))
);

ALTER TABLE ONLY p16_solicitacoes.providencia_protetiva_urgente FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE providencia_protetiva_urgente; Type: COMMENT; Schema: p16_solicitacoes; Owner: -
--

COMMENT ON TABLE p16_solicitacoes.providencia_protetiva_urgente IS 'Medida protetiva antecipada diante de risco imediato, vinculada a solicitacao sem converte-la em aceite automatico (RN-P16-06, DN-P16-06).';


--
-- Name: providencia_protetiva_urgente_providencia_id_seq; Type: SEQUENCE; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE p16_solicitacoes.providencia_protetiva_urgente ALTER COLUMN providencia_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p16_solicitacoes.providencia_protetiva_urgente_providencia_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: solicitacao_atendimento; Type: TABLE; Schema: p16_solicitacoes; Owner: -
--

CREATE TABLE p16_solicitacoes.solicitacao_atendimento (
    solicitacao_id bigint NOT NULL,
    organizacao_id bigint NOT NULL,
    unidade_id bigint NOT NULL,
    area_id bigint,
    codigo character varying(40) NOT NULL,
    solicitante_pessoa_id bigint NOT NULL,
    contato_solicitante character varying(120) NOT NULL,
    motivo text NOT NULL,
    urgencia_percebida character varying(20) NOT NULL,
    prioridade_atribuida character varying(20),
    status character varying(25) DEFAULT 'recebida'::character varying NOT NULL,
    solicitacao_referencia_id bigint,
    motivo_encerramento text,
    data_solicitacao timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT ck_sol_duplicada_ref CHECK ((((status)::text <> 'duplicada'::text) OR (solicitacao_referencia_id IS NOT NULL))),
    CONSTRAINT ck_sol_nao_autoref CHECK (((solicitacao_referencia_id IS NULL) OR (solicitacao_referencia_id <> solicitacao_id))),
    CONSTRAINT ck_sol_recusa_canc_motivo CHECK ((((status)::text <> ALL ((ARRAY['recusada'::character varying, 'cancelada'::character varying])::text[])) OR (motivo_encerramento IS NOT NULL))),
    CONSTRAINT solicitacao_atendimento_prioridade_atribuida_check CHECK (((prioridade_atribuida IS NULL) OR ((prioridade_atribuida)::text = ANY ((ARRAY['baixa'::character varying, 'media'::character varying, 'alta'::character varying, 'critica'::character varying])::text[])))),
    CONSTRAINT solicitacao_atendimento_status_check CHECK (((status)::text = ANY ((ARRAY['recebida'::character varying, 'em_triagem'::character varying, 'aguardando_complemento'::character varying, 'encaminhada'::character varying, 'recusada'::character varying, 'cancelada'::character varying, 'duplicada'::character varying])::text[]))),
    CONSTRAINT solicitacao_atendimento_urgencia_percebida_check CHECK (((urgencia_percebida)::text = ANY ((ARRAY['baixa'::character varying, 'media'::character varying, 'alta'::character varying, 'urgente'::character varying])::text[])))
);

ALTER TABLE ONLY p16_solicitacoes.solicitacao_atendimento FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE solicitacao_atendimento; Type: COMMENT; Schema: p16_solicitacoes; Owner: -
--

COMMENT ON TABLE p16_solicitacoes.solicitacao_atendimento IS 'Demanda inicial de atendimento tecnico (OBJ-08). Separa urgencia percebida do solicitante da prioridade definida pela gestora (DN-P16-01..04).';


--
-- Name: solicitacao_atendimento_solicitacao_id_seq; Type: SEQUENCE; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE p16_solicitacoes.solicitacao_atendimento ALTER COLUMN solicitacao_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p16_solicitacoes.solicitacao_atendimento_solicitacao_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: triagem_atendimento; Type: TABLE; Schema: p16_solicitacoes; Owner: -
--

CREATE TABLE p16_solicitacoes.triagem_atendimento (
    triagem_id bigint NOT NULL,
    solicitacao_id bigint NOT NULL,
    tecnico_responsavel_id bigint NOT NULL,
    vigente boolean DEFAULT true NOT NULL,
    data_triagem timestamp with time zone DEFAULT now() NOT NULL,
    analise_preliminar text NOT NULL,
    lacunas_identificadas text,
    indicacao_duplicidade_id bigint,
    parecer_rt_participacao_id bigint,
    parecer_rt_texto text
);

ALTER TABLE ONLY p16_solicitacoes.triagem_atendimento FORCE ROW LEVEL SECURITY;


--
-- Name: TABLE triagem_atendimento; Type: COMMENT; Schema: p16_solicitacoes; Owner: -
--

COMMENT ON TABLE p16_solicitacoes.triagem_atendimento IS 'Analise tecnica preliminar da solicitacao por tecnico habilitado, preservando historico em caso de troca de responsavel (DN-P16-05).';


--
-- Name: triagem_atendimento_triagem_id_seq; Type: SEQUENCE; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE p16_solicitacoes.triagem_atendimento ALTER COLUMN triagem_id ADD GENERATED BY DEFAULT AS IDENTITY (
    SEQUENCE NAME p16_solicitacoes.triagem_atendimento_triagem_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: vw_painel_triagem_encaminhamentos; Type: VIEW; Schema: p16_solicitacoes; Owner: -
--

CREATE VIEW p16_solicitacoes.vw_painel_triagem_encaminhamentos WITH (security_invoker='true') AS
 SELECT s.solicitacao_id,
    s.codigo AS solicitacao_codigo,
    u.nome AS unidade_nome,
    p_sol.nome_completo AS solicitante_nome,
    s.urgencia_percebida,
    s.prioridade_atribuida,
    s.status AS status_solicitacao,
    s.solicitacao_referencia_id,
    d.tipo_decisao,
    count(DISTINCT enc.encaminhamento_id) AS total_encaminhamentos,
    count(DISTINCT pp.providencia_id) AS total_providencias_urgentes
   FROM (((((p16_solicitacoes.solicitacao_atendimento s
     JOIN core.unidade_produtiva u ON ((u.unidade_id = s.unidade_id)))
     JOIN core.pessoa p_sol ON ((p_sol.pessoa_id = s.solicitante_pessoa_id)))
     LEFT JOIN p16_solicitacoes.decisao_atendimento d ON ((d.solicitacao_id = s.solicitacao_id)))
     LEFT JOIN p16_solicitacoes.encaminhamento_atendimento enc ON ((enc.solicitacao_id = s.solicitacao_id)))
     LEFT JOIN p16_solicitacoes.providencia_protetiva_urgente pp ON ((pp.solicitacao_id = s.solicitacao_id)))
  GROUP BY s.solicitacao_id, s.codigo, u.nome, p_sol.nome_completo, s.urgencia_percebida, s.prioridade_atribuida, s.status, s.solicitacao_referencia_id, d.tipo_decisao;


--
-- Data for Name: area_manejo; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.area_manejo (area_id, unidade_id, codigo, nome, tipo_area, area_hectares, origem_medida_area) FROM stdin;
1	1	T1-EUC	Talhao 1 - Renques de Eucalipto	talhao	12.50	medida
2	1	PIQ-02	Piquete 02 - Brachiaria Sombreada	piquete	8.20	medida
3	1	RENQ-02	Renque Leste 02	renque	4.10	calculada
4	2	PIQ-VV01	Piquete Principal Vale Verde	piquete	15.00	informada
5	3	GLB-SA01	Gleba Norte Serra Alta	talhao	10.00	informada
\.


--
-- Data for Name: atividade_manejo; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.atividade_manejo (atividade_id, organizacao_id, unidade_id, area_id, lote_animal_id, versao_orientacao_id, atividade_antecedente_id, codigo, descricao, tipo_atividade, quantidade_prevista, unidade_medida, prazo_previsto, criterio_conclusao, responsavel_principal_id, status, motivo_cancelamento, cancelado_por_id, cancelado_em, concluida_em) FROM stdin;
1	1	1	1	\N	1	\N	ATIV-2026-001	Implantacao inicial de mudas de eucalipto nos renques do Talhao 1	implantacao_mudas	300.00	mudas	2026-10-18	Alinhamento dos renques conferido, covas adubadas e 300 mudas implantadas com registro fotografico.	3	concluida	\N	\N	\N	2026-10-17 16:30:00-03
2	1	1	3	\N	2	\N	ATIV-2026-002	Poda de conducao das arvores jovens do Renque Leste 02	manejo_arboreo	80.00	arvores	2026-10-25	Poda limpa sem lascamento e residuos alinhados na entrelinha.	3	aguardando_conferencia	\N	\N	\N	\N
3	1	1	2	1	3	\N	ATIV-2026-003	Movimentacao do Lote B01 para novo piquete rotacionado	movimentacao_lote	28.00	animais	2026-10-24	Lote transferido com acesso verificado a agua e sombra sem estresse.	3	suspensa	\N	\N	\N	\N
4	1	1	2	1	3	\N	ATIV-2026-004	Remanejo programado do Lote B01 (bloqueado por restricao veterinaria vigente)	movimentacao_lote	28.00	animais	2026-11-15	Verificacao tecnica, operacional e ausencia de restricao veterinaria vigente.	3	planejada	\N	\N	\N	\N
5	1	1	1	\N	1	1	ATIV-2026-005	Implantacao complementar de mudas de eucalipto no Talhao 1 (faixa sul)	implantacao_mudas	150.00	mudas	2026-11-20	Plantio conforme espacamento 3x2m com mudas conferidas disponiveis.	3	liberada	\N	\N	\N	\N
6	1	2	4	\N	4	\N	ATIV-2026-006	Avaliacao e manejo de forragem no Sitio Vale Verde (UP-02)	manejo_pastagem	15.00	hectares	2026-11-25	Registro de altura de pasto e oferta de forragem conferido.	2	planejada	\N	\N	\N	\N
\.


--
-- Data for Name: documento_evidencia; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.documento_evidencia (evidencia_id, organizacao_id, unidade_id, natureza, titulo, descricao_conteudo, referencia_arquivo_uri, data_fato, origem_informacao, autor_pessoa_id, registrador_participacao_id, registrado_em) FROM stdin;
1	1	1	fotografia	Foto renques Talhao 1 apos retrabalho	Registro fotografico do alinhamento corrigido e coroamento das mudas no Talhao 1.	storage://silvipro/up01/ativ001_foto_retrabalho.jpg	2026-10-16 15:20:00-03	Operador em campo	3	3	2026-12-10 13:23:13.595149-03
2	1	1	medicao	Medicao de espacamento Talhao 1	Amostragem de 20 pontos confirmando espacamento 3,0m x 2,0m.	storage://silvipro/up01/ativ001_medicao.pdf	2026-10-16 16:00:00-03	Operador em campo	3	3	2026-12-10 13:23:13.595149-03
3	1	1	relato_identificado	Relato de claudicacao Lote B01	Relato imediato de Joao sem fotografia devido a prioridade de protecao animal.	\N	2026-10-20 08:40:00-03	Relato direto de campo	3	3	2026-12-10 13:23:13.595149-03
4	1	1	documento_externo	Parecer Veterinario PV-2026-001	Resumo incorporado do parecer emitido por Dra. Livia Moreira (CRMV-MG 9876).	storage://silvipro/up01/parecer_vet_001_v2.pdf	2026-10-21 17:00:00-03	Especialista veterinaria externa	7	2	2026-12-10 13:23:13.595149-03
5	1	1	fotografia	Foto pastagem Piquete 02 - Rafael	Imagem enviada pelo produtor mostrando falhas de cobertura sob sombra.	storage://silvipro/up01/sol001_piquete02.jpg	2026-10-25 10:15:00-03	Produtor proprietario	5	5	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: lote_animal; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.lote_animal (lote_animal_id, organizacao_id, unidade_id, area_atual_id, codigo_lote, categoria, efetivo_atual, ativo) FROM stdin;
1	1	1	2	LOTE-B01	Vacas em lactacao Girolando	28	t
2	1	1	1	LOTE-B02	Novilhas de recria	19	t
3	1	2	4	LOTE-C01	Bovinos de corte Nelore	45	t
\.


--
-- Data for Name: ocorrencia_campo; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.ocorrencia_campo (ocorrencia_id, organizacao_id, unidade_id, area_id, codigo, origem_processo, descricao, gravidade, status, relator_pessoa_id, registrador_participacao_id, responsavel_analise_id, data_fato, criado_em) FROM stdin;
1	1	1	2	OCOR-2026-001	P06	Risco ao bem-estar animal: duas vacas do Lote B01 apresentaram claudicacao e estresse termico durante tentativa de movimentacao; trabalho interrompido imediatamente.	alta	em_analise	3	3	2	2026-10-20 08:40:00-03	2026-12-10 13:23:13.595149-03
2	1	1	1	OCOR-2026-002	P12	Divergencia no recebimento ENT-2026-001: lote de mudas nativas entregue com identificacao divergente da especie prevista e raizes enoveladas.	media	em_tratamento	3	2	2	2026-10-10 11:15:00-03	2026-12-10 13:23:13.595149-03
3	1	1	2	OCOR-2026-003	P16	Rebaixamento irregular de pastagem sob copa densa no Piquete 02 relatado pelo produtor Rafael.	media	registrada	5	2	2	2026-10-26 15:00:00-03	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: organizacao; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.organizacao (organizacao_id, codigo, nome, tipo, ativa, criado_em) FROM stdin;
1	IAPS	Instituto de Apoio a Producao Silvipastoril	instituto	t	2026-12-10 13:23:13.595149-03
2	COOP-SILVI	Cooperativa Regional Silvipastoril do Cerrado	cooperativa	t	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: participacao_organizacional; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.participacao_organizacional (participacao_id, pessoa_id, organizacao_id, papel_negocio, status, data_inicio, data_fim, motivo_alteracao, autorizado_por_pessoa_id, criado_em) FROM stdin;
1	1	1	gestor	ativa	2026-01-10	\N	Gestora titular do programa IAPS.	1	2026-12-10 13:23:13.595149-03
2	2	1	tecnico	ativa	2026-01-15	\N	Tecnico extensionista designado.	1	2026-12-10 13:23:13.595149-03
3	3	1	operador_campo	ativa	2026-02-01	\N	Operador de campo atribuido a UP-01.	1	2026-12-10 13:23:13.595149-03
4	4	1	responsavel_tecnica	ativa	2026-01-10	\N	Responsavel tecnica habilitada (CREA-MG 11223).	1	2026-12-10 13:23:13.595149-03
5	5	1	produtor	ativa	2026-03-01	\N	Produtor titular da Fazenda Boa Esperanca (UP-01).	1	2026-12-10 13:23:13.595149-03
6	8	1	admin_organizacional	ativa	2026-01-10	\N	Apoio administrativo para gestao de acessos IAPS.	1	2026-12-10 13:23:13.595149-03
7	9	1	produtor	ativa	2026-04-10	\N	Produtora titular do Sitio Vale Verde (UP-02).	1	2026-12-10 13:23:13.595149-03
8	10	1	operador_campo	suspensa	2026-02-01	\N	Afastamento temporario: acesso revogado imediatamente (E02-P28).	1	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: participacao_unidade; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.participacao_unidade (participacao_unidade_id, participacao_id, unidade_id, representante_produtor, data_inicio, data_fim, fundamento) FROM stdin;
1	1	1	f	2026-03-01	\N	Gestao do programa IAPS
2	1	2	f	2026-04-10	\N	Gestao do programa IAPS
3	1	3	f	2026-05-01	\N	Gestao do programa IAPS
4	2	1	f	2026-03-01	\N	Designacao tecnica UP-01
5	2	2	f	2026-04-10	\N	Designacao tecnica UP-02
6	3	1	f	2026-03-01	\N	Designacao operacional exclusiva UP-01
7	4	1	f	2026-03-01	\N	Responsabilidade tecnica IAPS
8	4	2	f	2026-04-10	\N	Responsabilidade tecnica IAPS
9	4	3	f	2026-05-01	\N	Responsabilidade tecnica IAPS
10	5	1	t	2026-03-01	\N	Proprietario representante da UP-01
11	7	2	t	2026-04-10	\N	Proprietaria representante da UP-02
12	8	1	f	2026-03-01	\N	Atuacao anterior a suspensao
\.


--
-- Data for Name: pessoa; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.pessoa (pessoa_id, nome_completo, email, telefone, registro_profissional, natureza, ativa, criado_em) FROM stdin;
1	Helena Duarte	helena.duarte@iaps.org.br	(31) 99100-0001	\N	interna	t	2026-12-10 13:23:13.595149-03
2	Marcelo Costa	marcelo.costa@iaps.org.br	(31) 99100-0002	CREA-MG 44120	interna	t	2026-12-10 13:23:13.595149-03
3	Joao Batista Ferreira	joao.ferreira@iaps.org.br	(31) 99100-0003	\N	interna	t	2026-12-10 13:23:13.595149-03
4	Eng. Camila Nunes	camila.nunes@iaps.org.br	(31) 99100-0004	CREA-MG 11223	interna	t	2026-12-10 13:23:13.595149-03
5	Rafael Souza	rafael.souza@boaesperanca.rural	(31) 99200-0005	\N	produtor	t	2026-12-10 13:23:13.595149-03
6	Marina Lopes	marina@viveiromatanativa.com.br	(31) 99300-0006	\N	fornecedor_externo	t	2026-12-10 13:23:13.595149-03
7	Dra. Livia Moreira	livia.moreira@vetcampo.med.br	(31) 99400-0007	CRMV-MG 9876	especialista_externa	t	2026-12-10 13:23:13.595149-03
8	Lucas Andrade	lucas.andrade@iaps.org.br	(31) 99100-0008	\N	interna	t	2026-12-10 13:23:13.595149-03
9	Clara Mendes	clara.mendes@valeverde.rural	(64) 99500-0009	\N	produtor	t	2026-12-10 13:23:13.595149-03
10	Tiago Pereira	tiago.pereira@iaps.org.br	(31) 99100-0010	\N	interna	t	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: unidade_produtiva; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.unidade_produtiva (unidade_id, codigo, nome, localizacao_descricao, municipio, uf, finalidade, criado_em) FROM stdin;
1	UP-01	Fazenda Boa Esperanca	Estrada Vicinal Km 14, Zona Rural	Vicosa	MG	Sistema silvipastoril leiteiro com eucalipto em renques	2026-12-10 13:23:13.595149-03
2	UP-02	Sitio Vale Verde	Rodovia GO-210, Km 32, Corrego Sul	Rio Verde	GO	Integracao pecuaria de corte e arvores nativas dispersas	2026-12-10 13:23:13.595149-03
3	UP-03	Estancia Serra Alta	Bacia do Rio Pardo, Gleba 04	Vitoria da Conquista	BA	Unidade parceira em recuperacao de pastagem arborizada	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: versao_orientacao; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.versao_orientacao (versao_orientacao_id, organizacao_id, unidade_id, area_id, codigo_orientacao, numero_versao, versao_anterior_id, status, resumo_tecnico, autor_participacao_id, validador_participacao_id, data_decisao, motivo_decisao) FROM stdin;
1	1	1	1	ORI-UP01-001	1	\N	validada	Implantacao de 500 mudas de Eucalyptus urograndis em renques duplos espacamento 3x2m no Talhao 1.	2	4	2026-09-20 14:00:00-03	Validada pela RT Camila Nunes conforme protocolo regional.
2	1	1	3	ORI-UP01-002	1	\N	retirada	Poda de conducao ate 40% da copa no Renque Leste 02.	2	4	2026-10-22 10:30:00-03	Retirada por nova evidencia de estresse hidrico na area (Cenario 14.3.7).
3	1	1	2	ORI-UP01-003	1	\N	validada	Manejo rotacionado do Lote B01 entre Piquete 02 e area de sombra.	2	4	2026-10-05 09:00:00-03	Validada considerando sombreamento e acesso a agua.
4	1	2	4	ORI-UP02-001	1	\N	validada	Adubacao de manutencao da pastagem no Piquete Principal Vale Verde.	2	4	2026-10-12 11:00:00-03	Validada para condicoes do Cerrado GO.
\.


--
-- Data for Name: vinculo_acompanhamento; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.vinculo_acompanhamento (vinculo_id, organizacao_id, unidade_id, vinculo_anterior_id, status, data_inicio, data_fim, motivo_status, criado_em) FROM stdin;
1	1	1	\N	ativo	2026-03-01	\N	Admissao concluida com caracterizacao minima e autorizacao de entrada (P01).	2026-12-10 13:23:13.595149-03
2	1	2	\N	ativo	2026-04-10	\N	Admissao validada pela gestao do IAPS.	2026-12-10 13:23:13.595149-03
3	1	3	\N	suspenso	2026-05-01	\N	Pausa temporaria solicitada pelo produtor ate regularizacao de acesso (TR-01).	2026-12-10 13:23:13.595149-03
4	2	3	\N	ativo	2026-06-15	\N	Vinculo independente com outra organizacao (E02-P23).	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: visita_tecnica; Type: TABLE DATA; Schema: core; Owner: -
--

COPY core.visita_tecnica (visita_id, organizacao_id, unidade_id, codigo, motivo, status, data_prevista, tecnico_responsavel_id, criado_em) FROM stdin;
1	1	1	VIS-2026-001	Visita tecnica originada pelo encaminhamento da solicitacao SOL-2026-001 para avaliar pastagem no Piquete 02.	agendada	2026-11-05	2	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: avaliacao_agronomica_atividade; Type: TABLE DATA; Schema: p06_operacao; Owner: -
--

COPY p06_operacao.avaliacao_agronomica_atividade (avaliacao_agronomica_id, atividade_id) FROM stdin;
1	1
\.


--
-- Data for Name: avaliacao_agronomica_posterior; Type: TABLE DATA; Schema: p06_operacao; Owner: -
--

COPY p06_operacao.avaliacao_agronomica_posterior (avaliacao_agronomica_id, organizacao_id, unidade_id, area_id, data_avaliacao, metodo_avaliacao, resultado_observado, efeito_classificacao, responsavel_id, registrado_em) FROM stdin;
1	1	1	1	2026-11-10	Contagem de sobrevivencia aos 25 dias pos-plantio (amostragem censitaria)	Taxa de pegamento de 96,7% (290 de 300 mudas vigorosas), sem sinais de ataque de formigas.	favoravel	2	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: conferencia_execucao; Type: TABLE DATA; Schema: p06_operacao; Owner: -
--

COPY p06_operacao.conferencia_execucao (conferencia_id, atividade_id, registro_execucao_id, conferente_id, data_conferencia, criterio_aplicado, resultado, fundamento_decisao, parecer_rt_participacao_id, parecer_rt_texto) FROM stdin;
1	1	1	2	2026-10-14 10:00:00-03	Alinhamento 3x2m e coroamento completo no Talhao 1.	devolvida_retrabalho	Constatadas 45 covas desalinhadas no setor leste do Talhao 1; exigido retrabalho fisico antes da conclusao.	\N	\N
2	1	2	2	2026-10-17 16:30:00-03	Alinhamento 3x2m, coroamento e evidencias fotografica e metrica.	concluida	Retrabalho conferido em campo com medicao amostral e fotografias coerentes; criterio operacional atendido.	\N	\N
\.


--
-- Data for Name: evidencia_execucao; Type: TABLE DATA; Schema: p06_operacao; Owner: -
--

COPY p06_operacao.evidencia_execucao (registro_execucao_id, evidencia_id, finalidade) FROM stdin;
2	1	Comprovacao visual do realinhamento e coroamento apos retrabalho
2	2	Medicao amostral do espacamento 3x2m exigida pelo criterio de conclusao
4	3	Relato imediato de impedimento e protecao animal na suspensao
\.


--
-- Data for Name: execucao_participante; Type: TABLE DATA; Schema: p06_operacao; Owner: -
--

COPY p06_operacao.execucao_participante (registro_execucao_id, participacao_id, funcao_no_periodo) FROM stdin;
1	3	Operador principal de plantio
1	8	Auxiliar de coveamento e alinhamento
2	3	Operador responsavel pelo retrabalho
3	3	Operador de poda
4	3	Operador de manejo animal
\.


--
-- Data for Name: liberacao_atividade; Type: TABLE DATA; Schema: p06_operacao; Owner: -
--

COPY p06_operacao.liberacao_atividade (liberacao_id, atividade_id, versao_orientacao_id, numero_liberacao, confirmacao_tecnica_ok, tecnico_verificador_id, data_confirmacao_tecnica, confirmacao_operacional_ok, gestor_liberador_id, data_liberacao, observacoes, vigente) FROM stdin;
1	1	1	1	t	2	2026-10-11 08:00:00-03	t	1	2026-10-11 09:00:00-03	Primeira liberacao de plantio no Talhao 1.	f
2	1	1	2	t	2	2026-10-15 08:30:00-03	t	1	2026-10-15 09:15:00-03	Nova liberacao apos devolucao por retrabalho fisico de alinhamento.	t
3	2	2	1	t	2	2026-10-18 08:00:00-03	t	1	2026-10-18 09:00:00-03	Liberacao emitida quando ORI-UP01-002 ainda estava validada.	t
4	3	3	1	t	2	2026-10-19 14:00:00-03	t	1	2026-10-19 15:00:00-03	Liberacao anterior a ocorrencia de risco animal.	f
5	5	1	1	t	2	2026-11-01 08:00:00-03	t	1	2026-11-01 09:00:00-03	Liberacao vigente para implantacao complementar na faixa sul.	t
\.


--
-- Data for Name: registro_execucao; Type: TABLE DATA; Schema: p06_operacao; Owner: -
--

COPY p06_operacao.registro_execucao (registro_execucao_id, atividade_id, liberacao_id, versao_orientacao_usada_id, tipo_execucao, motivo_retrabalho, inicio_real, fim_real, termino_informado, data_termino_informado, descricao_realizado, quantidade_realizada, unidade_medida, executor_principal_id, registrador_id, informante_pessoa_id, registrado_em) FROM stdin;
1	1	1	1	servico_novo	\N	2026-10-12 07:30:00-03	2026-10-13 16:00:00-03	t	2026-10-13 16:30:00-03	Plantio inicial de 300 mudas nos renques do Talhao 1.	300.00	mudas	3	3	\N	2026-12-10 13:23:13.595149-03
2	1	2	1	retrabalho	Realinhamento de 45 covas fora do espacamento 3x2m e coroamento complementar.	2026-10-16 07:30:00-03	2026-10-16 15:30:00-03	t	2026-10-16 16:00:00-03	Replantio e realinhamento de 45 mudas nos renques corrigidos.	45.00	mudas	3	3	\N	2026-12-10 13:23:13.595149-03
3	2	3	2	servico_novo	\N	2026-10-19 07:30:00-03	2026-10-21 15:00:00-03	t	2026-10-21 15:30:00-03	Poda de conducao executada em 80 arvores do Renque Leste 02 conforme versao vigente no inicio.	80.00	arvores	3	3	\N	2026-12-10 13:23:13.595149-03
4	3	4	3	servico_novo	\N	2026-10-20 07:45:00-03	2026-10-20 08:35:00-03	f	\N	Iniciada conducao do Lote B01; interrompida apos 10 animais deslocados por sinal de claudicacao.	10.00	animais	3	3	\N	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: suspensao_atividade; Type: TABLE DATA; Schema: p06_operacao; Owner: -
--

COPY p06_operacao.suspensao_atividade (suspensao_id, atividade_id, registro_execucao_id, ocorrencia_id, momento_suspensao, motivo, realizado_parcial, envolve_risco, autor_participacao_id, justificativa_sem_ocorrencia, registrado_em) FROM stdin;
1	3	4	1	2026-10-20 08:35:00-03	Risco ao bem-estar animal: sinais de claudicacao e estresse termico no Lote B01.	10 animais retornados em seguranca a area sombreada com agua disponivel.	t	3	\N	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: conferencia_recebimento; Type: TABLE DATA; Schema: p12_mudas; Owner: -
--

COPY p12_mudas.conferencia_recebimento (conferencia_recebimento_id, entrega_id, item_entrega_id, conferente_id, data_conferencia, documentacao_suficiente, resultado, descricao_divergencia, esclarecimento_fornecedor, ocorrencia_id, proposta_substituicao, decisao_rt_substituicao, rt_participacao_id, parecer_rt) FROM stdin;
1	1	1	2	2026-10-10 11:00:00-03	t	conforme	\N	\N	\N	f	\N	\N	\N
2	1	2	2	2026-10-10 11:15:00-03	f	divergente	Divergencia de identificacao botanica e raizes enoveladas em 100% das bandejas.	Marina Lopes informou por e-mail que revisara o registro do canteiro (nao encerra ocorrencia - RN-P12-03).	2	f	\N	\N	\N
3	2	3	2	2026-10-18 10:00:00-03	t	conforme	\N	\N	\N	f	\N	\N	\N
4	2	4	2	2026-10-18 10:30:00-03	f	bloqueado	Fornecedora propos Corymbia citriodora no lugar da especie prescrita.	Marina ofereceu entrega imediata com menor custo.	\N	t	pendente	\N	\N
\.


--
-- Data for Name: entrega_mudas; Type: TABLE DATA; Schema: p12_mudas; Owner: -
--

COPY p12_mudas.entrega_mudas (entrega_id, organizacao_id, unidade_id, fornecedor_id, codigo_entrega, data_chegada, recebedor_id, observacoes_chegada, registrado_em) FROM stdin;
1	1	1	1	ENT-2026-001	2026-10-10	3	Chegada de mudas de eucalipto e lote de nativas na Fazenda Boa Esperanca.	2026-12-10 13:23:13.595149-03
2	1	1	1	ENT-2026-002	2026-10-18	3	Segunda entrega parcial do lote VMN-EUC-2026-01 e proposta de especie substituta.	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: fornecedor; Type: TABLE DATA; Schema: p12_mudas; Owner: -
--

COPY p12_mudas.fornecedor (fornecedor_id, organizacao_id, nome_viveiro, contato_pessoa_id, municipio, uf, ativo) FROM stdin;
1	1	Viveiro Mata Nativa Ltda	6	Ponte Nova	MG	t
\.


--
-- Data for Name: item_entrega; Type: TABLE DATA; Schema: p12_mudas; Owner: -
--

COPY p12_mudas.item_entrega (item_entrega_id, entrega_id, lote_mudas_id, especie_declarada, quantidade_declarada, quantidade_conferida_disponivel, condicao_observada, lacunas_identificadas, situacao_conferencia) FROM stdin;
1	1	1	Eucalyptus urograndis (Clone I144)	500	480	Mudas rustificadas com altura media 28cm; 20 unidades avariadas no transporte.	\N	conforme
2	1	2	Handroanthus impetiginosus (Ipe-roxo)	100	0	Especie entregue aparenta divergencia morfologica e sistema radicular enovelado.	Aguardando esclarecimento de origem e parecer tecnico.	divergente
3	2	1	Eucalyptus urograndis (Clone I144)	200	200	Mudas em excelente estado sanitario e substrato integro.	\N	conforme
4	2	\N	Corymbia citriodora (proposta substituta)	120	\N	Material disponibilizado pela fornecedora como alternativa sem aprovacao previa.	Sem documento de lote confirmado; aguarda avaliacao da RT.	pendente
\.


--
-- Data for Name: item_entrega_documento; Type: TABLE DATA; Schema: p12_mudas; Owner: -
--

COPY p12_mudas.item_entrega_documento (item_entrega_id, registro_origem_id) FROM stdin;
1	1
2	2
3	1
\.


--
-- Data for Name: lote_mudas; Type: TABLE DATA; Schema: p12_mudas; Owner: -
--

COPY p12_mudas.lote_mudas (lote_mudas_id, fornecedor_id, codigo_lote_fornecedor, especie_declarada, procedencia_declarada, observacao_origem) FROM stdin;
1	1	VMN-EUC-2026-01	Eucalyptus urograndis (Clone I144)	Matriz clonal certificada Viveiro Mata Nativa - Lote Outono/2026	Declaracao recebida via documento externo enviado por Marina Lopes.
2	1	VMN-NAT-2026-07	Handroanthus impetiginosus (Ipe-roxo)	Coleta de matrizes regionais Zona da Mata MG	Lote sujeito a conferencia de especie na chegada.
\.


--
-- Data for Name: registro_origem; Type: TABLE DATA; Schema: p12_mudas; Owner: -
--

COPY p12_mudas.registro_origem (registro_origem_id, organizacao_id, lote_mudas_id, tipo_documento, codigo_documento, emissor, data_emissao, referencia_conteudo, informante_pessoa_id, registrador_id, registrado_em) FROM stdin;
1	1	1	Termo de Procedencia de Mudas	TPM-2026-0891	Viveiro Mata Nativa Ltda	2026-10-08	storage://silvipro/p12/tpm_2026_0891.pdf	6	2	2026-12-10 13:23:13.595149-03
2	1	2	Declaracao de Lote do Viveiro	DLV-2026-0144	Viveiro Mata Nativa Ltda	2026-10-09	storage://silvipro/p12/dlv_2026_0144.pdf	6	2	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: uso_muda_atividade; Type: TABLE DATA; Schema: p12_mudas; Owner: -
--

COPY p12_mudas.uso_muda_atividade (uso_muda_id, item_entrega_id, atividade_id, registro_execucao_id, area_id, quantidade_utilizada, unidade_medida, data_aplicacao, registrador_id, registrado_em) FROM stdin;
1	1	1	1	1	300	mudas	2026-10-12	3	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: incorporacao_parecer; Type: TABLE DATA; Schema: p14_veterinario; Owner: -
--

COPY p14_veterinario.incorporacao_parecer (incorporacao_id, manifestacao_id, versao_orientacao_id, atividade_id, incorporado_por_id, data_incorporacao, fundamento_uso) FROM stdin;
1	2	3	3	2	2026-12-10 13:23:13.595149-03	Incorporado ao acompanhamento da ATIV-2026-003 e submetido a ciencia da RT Camila para revisao de manejo integrado.
\.


--
-- Data for Name: manifestacao_parecer; Type: TABLE DATA; Schema: p14_veterinario; Owner: -
--

COPY p14_veterinario.manifestacao_parecer (manifestacao_id, parecer_id, numero_emissao, manifestacao_anterior_id, data_emissao_profissional, data_registro, registrador_id, conclusao, limites_parecer, trecho_fundamento, motivo_retificacao, vigente) FROM stdin;
1	1	1	\N	2026-10-20	2026-12-10 13:23:13.595149-03	2	Recomenda-se manter o Lote B01 sem deslocamentos longos por 15 dias em piquete sombreado com agua ad libitum.	Valido exclusivamente para o Lote B01; nao substitui avaliacao de pastagem nem validacao integrada.	Inspecao preliminar baseada no relato de campo OCOR-2026-001.	\N	f
2	1	2	1	2026-10-21	2026-12-10 13:23:13.595149-03	2	Retificacao apos visita clinica externa: manter restricao de movimentacao do Lote B01 ate reavaliacao profissional expressa.	Aplicavel apenas ao Lote B01; nao abrange Lote B02 nem libera atividades operacionais automaticamente.	Avaliacao presencial dos cascos e indice de estresse termico em 21/10/2026.	Nova evidencia presencial constatou necessidade de condicionar liberacao a reavaliacao veterinaria, nao apenas prazo fixo.	t
\.


--
-- Data for Name: parecer_solicitacao_vinculo; Type: TABLE DATA; Schema: p14_veterinario; Owner: -
--

COPY p14_veterinario.parecer_solicitacao_vinculo (parecer_id, solicitacao_parecer_id) FROM stdin;
1	1
\.


--
-- Data for Name: parecer_veterinario; Type: TABLE DATA; Schema: p14_veterinario; Owner: -
--

COPY p14_veterinario.parecer_veterinario (parecer_id, organizacao_id, unidade_id, codigo, autora_profissional_id, escopo_analise, referencia_documento_externo, criado_em) FROM stdin;
1	1	1	PV-2026-001	7	Avaliacao de condicao locomotora e conforto termico do Lote B01 na Fazenda Boa Esperanca (sem prontuario clinico completo).	Oficio Tecnico CRMV-MG-9876/2026-042	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: restricao_veterinaria; Type: TABLE DATA; Schema: p14_veterinario; Owner: -
--

COPY p14_veterinario.restricao_veterinaria (restricao_id, manifestacao_id, lote_animal_id, descricao_restricao, data_inicio_vigencia, data_fim_prevista, condicao_cessacao, status, data_cessacao, fundamento_cessacao, confirmado_por_profissional_id, registrador_cessacao_id) FROM stdin;
1	2	1	Proibida movimentacao de longa distancia ou troca de piquete do Lote B01 ate nova reavaliacao veterinaria.	2026-10-21	\N	Confirmacao expressa da Dra. Livia Moreira apos recuperacao locomotora dos animais.	vigente	\N	\N	\N	\N
2	1	2	Restricao preventiva de acesso ao corredor umido para o Lote B02 por 5 dias.	2026-10-12	2026-10-17	Secagem do corredor e confirmacao veterinaria.	cessada	2026-10-18	Corredor drenado e inspecionado sem risco podal conforme confirmacao da Dra. Livia.	7	2
\.


--
-- Data for Name: solicitacao_parecer; Type: TABLE DATA; Schema: p14_veterinario; Owner: -
--

COPY p14_veterinario.solicitacao_parecer (solicitacao_parecer_id, organizacao_id, unidade_id, codigo, solicitante_id, contexto_questao, informacao_requerida, periodo_interesse_inicio, periodo_interesse_fim, canal_externo_contato, status, criado_em) FROM stdin;
1	1	1	SOL-VET-2026-001	2	Durante a tentativa de movimentacao do Lote B01 (ATIV-2026-003), duas vacas apresentaram claudicacao e estresse termico.	Avaliacao sobre restricoes de deslocamento e condicoes de bem-estar necessarias para manejo futuro do Lote B01.	2026-10-20	2026-11-30	E-mail institucional e telefone direto com Dra. Livia Moreira (fora do SilviPro)	respondida	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: solicitacao_parecer_alvo; Type: TABLE DATA; Schema: p14_veterinario; Owner: -
--

COPY p14_veterinario.solicitacao_parecer_alvo (alvo_id, solicitacao_parecer_id, lote_animal_id, ocorrencia_id) FROM stdin;
1	1	1	1
\.


--
-- Data for Name: complemento_solicitacao; Type: TABLE DATA; Schema: p16_solicitacoes; Owner: -
--

COPY p16_solicitacoes.complemento_solicitacao (complemento_id, solicitacao_id, tipo, autor_pessoa_id, registrador_id, conteudo, evidencia_id, registrado_em) FROM stdin;
1	1	resposta	5	5	Segue fotografia da area mais afetada sob as arvores do Piquete 02.	5	2026-12-10 13:23:13.595149-03
2	3	pedido	2	2	Favor informar a extensao aproximada da cerca rompida e se alguma muda ja foi pisoteada.	\N	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: decisao_atendimento; Type: TABLE DATA; Schema: p16_solicitacoes; Owner: -
--

COPY p16_solicitacoes.decisao_atendimento (decisao_id, solicitacao_id, gestor_decisor_id, tipo_decisao, prioridade_atribuida, vinculo_verificado_id, justificativa, data_decisao) FROM stdin;
1	1	1	aceita_encaminhamento	alta	1	Vinculo ativo confirmado e disponibilidade de equipe tecnica para visita na primeira semana de novembro.	2026-12-10 13:23:13.595149-03
2	2	1	duplicada	\N	1	Duplicidade confirmada com base na triagem tecnica; acompanhamento mantido na SOL-2026-001.	2026-12-10 13:23:13.595149-03
3	5	1	recusada	\N	1	Demanda de natureza comercial/fiscal fora da fronteira de atuacao do IAPS.	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: encaminhamento_atendimento; Type: TABLE DATA; Schema: p16_solicitacoes; Owner: -
--

COPY p16_solicitacoes.encaminhamento_atendimento (encaminhamento_id, decisao_id, solicitacao_id, tipo_destino, descricao, responsavel_principal_id, visita_id, ocorrencia_id, atividade_id, versao_orientacao_id, data_encaminhamento) FROM stdin;
1	1	1	visita_tecnica	Agendar visita tecnica VIS-2026-001 para medicao de sombreamento e forragem no Piquete 02.	2	1	\N	\N	\N	2026-12-10 13:23:13.595149-03
2	1	1	ocorrencia_campo	Acompanhar ocorrencia OCOR-2026-003 referente ao rebaixamento da pastagem.	2	\N	3	\N	\N	2026-12-10 13:23:13.595149-03
\.


--
-- Data for Name: providencia_protetiva_urgente; Type: TABLE DATA; Schema: p16_solicitacoes; Owner: -
--

COPY p16_solicitacoes.providencia_protetiva_urgente (providencia_id, solicitacao_id, area_id, fato_ocorrido, momento_fato, momento_registro, motivo_urgencia, autorizacao_previa_ref, realizado, responsavel_id, evidencia_id, justificativa_ausencia_evidencia) FROM stdin;
1	3	1	Rompimento de 15m de cerca divisoria adjacente ao Talhao 1.	2026-10-27 07:30:00-03	2026-12-10 13:23:13.595149-03	Risco iminente de entrada de bovinos e destruicao das mudas recem-implantadas.	Autorizacao de entrada vigente no vinculo UP-01 e concordancia imediata do produtor Rafael Souza.	Isolamento emergencial com fio eletrificado provisorio ate reparo definitivo.	3	\N	Registro realizado sem foto imediata devido a prioridade de contencao do rebanho (DN-P16-06).
\.


--
-- Data for Name: solicitacao_atendimento; Type: TABLE DATA; Schema: p16_solicitacoes; Owner: -
--

COPY p16_solicitacoes.solicitacao_atendimento (solicitacao_id, organizacao_id, unidade_id, area_id, codigo, solicitante_pessoa_id, contato_solicitante, motivo, urgencia_percebida, prioridade_atribuida, status, solicitacao_referencia_id, motivo_encerramento, data_solicitacao) FROM stdin;
1	1	1	2	SOL-2026-001	5	(31) 99200-0005 / rafael.souza@boaesperanca.rural	Queda visivel na oferta de forragem sob as copas do Piquete 02 nas ultimas tres semanas.	alta	alta	encaminhada	\N	\N	2026-10-25 10:10:00-03
2	1	1	2	SOL-2026-002	5	(31) 99200-0005	Reforco de pedido sobre o mesmo problema de sombreamento e pasto ralo no Piquete 02.	urgente	\N	duplicada	1	Confirmada duplicidade sobre a mesma area e episodio acompanhado em SOL-2026-001.	2026-10-26 08:20:00-03
3	1	1	1	SOL-2026-003	5	(31) 99200-0005	Cerca danificada proxima as mudas recem-implantadas com risco de entrada de gado.	urgente	\N	aguardando_complemento	\N	\N	2026-10-27 07:15:00-03
4	1	2	4	SOL-2026-004	9	(64) 99500-0009	Solicitacao de orientacao para adubacao de cobertura no Piquete Principal Vale Verde.	media	\N	recebida	\N	\N	2026-10-28 09:00:00-03
5	1	1	\N	SOL-2026-005	5	(31) 99200-0005	Pedido de intermediacao comercial e emissao de nota fiscal de venda de animais.	baixa	\N	recusada	\N	Fora do escopo institucional do SilviPro: vendas, notas fiscais e intermediacao comercial nao integram o programa (E02-P06, TR-07).	2026-10-24 14:00:00-03
\.


--
-- Data for Name: triagem_atendimento; Type: TABLE DATA; Schema: p16_solicitacoes; Owner: -
--

COPY p16_solicitacoes.triagem_atendimento (triagem_id, solicitacao_id, tecnico_responsavel_id, vigente, data_triagem, analise_preliminar, lacunas_identificadas, indicacao_duplicidade_id, parecer_rt_participacao_id, parecer_rt_texto) FROM stdin;
1	1	2	t	2026-12-10 13:23:13.595149-03	Demanda pertinente ao acompanhamento silvipastoril; requer visita tecnica de avaliacao de luz e forragem e registro de ocorrencia.	\N	\N	4	Avaliar necessidade de desrama ou ajuste de lotacao apos medicao em visita.
2	2	2	t	2026-12-10 13:23:13.595149-03	Verificada identidade de unidade, Piquete 02 e episodio em andamento na SOL-2026-001; recomenda-se classificar como duplicada.	\N	1	\N	\N
3	3	2	t	2026-12-10 13:23:13.595149-03	Risco imediato contido por protecao provisoria; faltam detalhes da extensao do dano para definir encaminhamento definitivo.	Extensao em metros e contagem de mudas afetadas.	\N	\N	\N
\.


--
-- Name: area_manejo_area_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.area_manejo_area_id_seq', 6, true);


--
-- Name: atividade_manejo_atividade_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.atividade_manejo_atividade_id_seq', 6, true);


--
-- Name: documento_evidencia_evidencia_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.documento_evidencia_evidencia_id_seq', 5, true);


--
-- Name: lote_animal_lote_animal_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.lote_animal_lote_animal_id_seq', 3, true);


--
-- Name: ocorrencia_campo_ocorrencia_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.ocorrencia_campo_ocorrencia_id_seq', 3, true);


--
-- Name: organizacao_organizacao_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.organizacao_organizacao_id_seq', 2, true);


--
-- Name: participacao_organizacional_participacao_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.participacao_organizacional_participacao_id_seq', 8, true);


--
-- Name: participacao_unidade_participacao_unidade_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.participacao_unidade_participacao_unidade_id_seq', 12, true);


--
-- Name: pessoa_pessoa_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.pessoa_pessoa_id_seq', 10, true);


--
-- Name: unidade_produtiva_unidade_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.unidade_produtiva_unidade_id_seq', 3, true);


--
-- Name: versao_orientacao_versao_orientacao_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.versao_orientacao_versao_orientacao_id_seq', 4, true);


--
-- Name: vinculo_acompanhamento_vinculo_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.vinculo_acompanhamento_vinculo_id_seq', 4, true);


--
-- Name: visita_tecnica_visita_id_seq; Type: SEQUENCE SET; Schema: core; Owner: -
--

SELECT pg_catalog.setval('core.visita_tecnica_visita_id_seq', 1, true);


--
-- Name: avaliacao_agronomica_posterior_avaliacao_agronomica_id_seq; Type: SEQUENCE SET; Schema: p06_operacao; Owner: -
--

SELECT pg_catalog.setval('p06_operacao.avaliacao_agronomica_posterior_avaliacao_agronomica_id_seq', 1, true);


--
-- Name: conferencia_execucao_conferencia_id_seq; Type: SEQUENCE SET; Schema: p06_operacao; Owner: -
--

SELECT pg_catalog.setval('p06_operacao.conferencia_execucao_conferencia_id_seq', 4, true);


--
-- Name: liberacao_atividade_liberacao_id_seq; Type: SEQUENCE SET; Schema: p06_operacao; Owner: -
--

SELECT pg_catalog.setval('p06_operacao.liberacao_atividade_liberacao_id_seq', 6, true);


--
-- Name: registro_execucao_registro_execucao_id_seq; Type: SEQUENCE SET; Schema: p06_operacao; Owner: -
--

SELECT pg_catalog.setval('p06_operacao.registro_execucao_registro_execucao_id_seq', 5, true);


--
-- Name: suspensao_atividade_suspensao_id_seq; Type: SEQUENCE SET; Schema: p06_operacao; Owner: -
--

SELECT pg_catalog.setval('p06_operacao.suspensao_atividade_suspensao_id_seq', 1, true);


--
-- Name: conferencia_recebimento_conferencia_recebimento_id_seq; Type: SEQUENCE SET; Schema: p12_mudas; Owner: -
--

SELECT pg_catalog.setval('p12_mudas.conferencia_recebimento_conferencia_recebimento_id_seq', 4, true);


--
-- Name: entrega_mudas_entrega_id_seq; Type: SEQUENCE SET; Schema: p12_mudas; Owner: -
--

SELECT pg_catalog.setval('p12_mudas.entrega_mudas_entrega_id_seq', 2, true);


--
-- Name: fornecedor_fornecedor_id_seq; Type: SEQUENCE SET; Schema: p12_mudas; Owner: -
--

SELECT pg_catalog.setval('p12_mudas.fornecedor_fornecedor_id_seq', 1, true);


--
-- Name: item_entrega_item_entrega_id_seq; Type: SEQUENCE SET; Schema: p12_mudas; Owner: -
--

SELECT pg_catalog.setval('p12_mudas.item_entrega_item_entrega_id_seq', 5, true);


--
-- Name: lote_mudas_lote_mudas_id_seq; Type: SEQUENCE SET; Schema: p12_mudas; Owner: -
--

SELECT pg_catalog.setval('p12_mudas.lote_mudas_lote_mudas_id_seq', 2, true);


--
-- Name: registro_origem_registro_origem_id_seq; Type: SEQUENCE SET; Schema: p12_mudas; Owner: -
--

SELECT pg_catalog.setval('p12_mudas.registro_origem_registro_origem_id_seq', 2, true);


--
-- Name: uso_muda_atividade_uso_muda_id_seq; Type: SEQUENCE SET; Schema: p12_mudas; Owner: -
--

SELECT pg_catalog.setval('p12_mudas.uso_muda_atividade_uso_muda_id_seq', 4, true);


--
-- Name: incorporacao_parecer_incorporacao_id_seq; Type: SEQUENCE SET; Schema: p14_veterinario; Owner: -
--

SELECT pg_catalog.setval('p14_veterinario.incorporacao_parecer_incorporacao_id_seq', 1, true);


--
-- Name: manifestacao_parecer_manifestacao_id_seq; Type: SEQUENCE SET; Schema: p14_veterinario; Owner: -
--

SELECT pg_catalog.setval('p14_veterinario.manifestacao_parecer_manifestacao_id_seq', 3, true);


--
-- Name: parecer_veterinario_parecer_id_seq; Type: SEQUENCE SET; Schema: p14_veterinario; Owner: -
--

SELECT pg_catalog.setval('p14_veterinario.parecer_veterinario_parecer_id_seq', 1, true);


--
-- Name: restricao_veterinaria_restricao_id_seq; Type: SEQUENCE SET; Schema: p14_veterinario; Owner: -
--

SELECT pg_catalog.setval('p14_veterinario.restricao_veterinaria_restricao_id_seq', 2, true);


--
-- Name: solicitacao_parecer_alvo_alvo_id_seq; Type: SEQUENCE SET; Schema: p14_veterinario; Owner: -
--

SELECT pg_catalog.setval('p14_veterinario.solicitacao_parecer_alvo_alvo_id_seq', 1, true);


--
-- Name: solicitacao_parecer_solicitacao_parecer_id_seq; Type: SEQUENCE SET; Schema: p14_veterinario; Owner: -
--

SELECT pg_catalog.setval('p14_veterinario.solicitacao_parecer_solicitacao_parecer_id_seq', 1, true);


--
-- Name: complemento_solicitacao_complemento_id_seq; Type: SEQUENCE SET; Schema: p16_solicitacoes; Owner: -
--

SELECT pg_catalog.setval('p16_solicitacoes.complemento_solicitacao_complemento_id_seq', 2, true);


--
-- Name: decisao_atendimento_decisao_id_seq; Type: SEQUENCE SET; Schema: p16_solicitacoes; Owner: -
--

SELECT pg_catalog.setval('p16_solicitacoes.decisao_atendimento_decisao_id_seq', 4, true);


--
-- Name: encaminhamento_atendimento_encaminhamento_id_seq; Type: SEQUENCE SET; Schema: p16_solicitacoes; Owner: -
--

SELECT pg_catalog.setval('p16_solicitacoes.encaminhamento_atendimento_encaminhamento_id_seq', 3, true);


--
-- Name: providencia_protetiva_urgente_providencia_id_seq; Type: SEQUENCE SET; Schema: p16_solicitacoes; Owner: -
--

SELECT pg_catalog.setval('p16_solicitacoes.providencia_protetiva_urgente_providencia_id_seq', 1, true);


--
-- Name: solicitacao_atendimento_solicitacao_id_seq; Type: SEQUENCE SET; Schema: p16_solicitacoes; Owner: -
--

SELECT pg_catalog.setval('p16_solicitacoes.solicitacao_atendimento_solicitacao_id_seq', 7, true);


--
-- Name: triagem_atendimento_triagem_id_seq; Type: SEQUENCE SET; Schema: p16_solicitacoes; Owner: -
--

SELECT pg_catalog.setval('p16_solicitacoes.triagem_atendimento_triagem_id_seq', 3, true);


--
-- Name: area_manejo area_manejo_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.area_manejo
    ADD CONSTRAINT area_manejo_pkey PRIMARY KEY (area_id);


--
-- Name: atividade_manejo atividade_manejo_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.atividade_manejo
    ADD CONSTRAINT atividade_manejo_pkey PRIMARY KEY (atividade_id);


--
-- Name: documento_evidencia documento_evidencia_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.documento_evidencia
    ADD CONSTRAINT documento_evidencia_pkey PRIMARY KEY (evidencia_id);


--
-- Name: lote_animal lote_animal_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.lote_animal
    ADD CONSTRAINT lote_animal_pkey PRIMARY KEY (lote_animal_id);


--
-- Name: ocorrencia_campo ocorrencia_campo_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.ocorrencia_campo
    ADD CONSTRAINT ocorrencia_campo_pkey PRIMARY KEY (ocorrencia_id);


--
-- Name: organizacao organizacao_codigo_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.organizacao
    ADD CONSTRAINT organizacao_codigo_key UNIQUE (codigo);


--
-- Name: organizacao organizacao_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.organizacao
    ADD CONSTRAINT organizacao_pkey PRIMARY KEY (organizacao_id);


--
-- Name: participacao_organizacional participacao_organizacional_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.participacao_organizacional
    ADD CONSTRAINT participacao_organizacional_pkey PRIMARY KEY (participacao_id);


--
-- Name: participacao_unidade participacao_unidade_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.participacao_unidade
    ADD CONSTRAINT participacao_unidade_pkey PRIMARY KEY (participacao_unidade_id);


--
-- Name: pessoa pessoa_email_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.pessoa
    ADD CONSTRAINT pessoa_email_key UNIQUE (email);


--
-- Name: pessoa pessoa_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.pessoa
    ADD CONSTRAINT pessoa_pkey PRIMARY KEY (pessoa_id);


--
-- Name: unidade_produtiva unidade_produtiva_codigo_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.unidade_produtiva
    ADD CONSTRAINT unidade_produtiva_codigo_key UNIQUE (codigo);


--
-- Name: unidade_produtiva unidade_produtiva_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.unidade_produtiva
    ADD CONSTRAINT unidade_produtiva_pkey PRIMARY KEY (unidade_id);


--
-- Name: area_manejo uq_area_unidade_codigo; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.area_manejo
    ADD CONSTRAINT uq_area_unidade_codigo UNIQUE (unidade_id, codigo);


--
-- Name: atividade_manejo uq_atividade_org_codigo; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.atividade_manejo
    ADD CONSTRAINT uq_atividade_org_codigo UNIQUE (organizacao_id, codigo);


--
-- Name: lote_animal uq_lote_org_uni_cod; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.lote_animal
    ADD CONSTRAINT uq_lote_org_uni_cod UNIQUE (organizacao_id, unidade_id, codigo_lote);


--
-- Name: ocorrencia_campo uq_ocorrencia_org_codigo; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.ocorrencia_campo
    ADD CONSTRAINT uq_ocorrencia_org_codigo UNIQUE (organizacao_id, codigo);


--
-- Name: versao_orientacao uq_versao_orientacao; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.versao_orientacao
    ADD CONSTRAINT uq_versao_orientacao UNIQUE (organizacao_id, codigo_orientacao, numero_versao);


--
-- Name: visita_tecnica uq_visita_org_codigo; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.visita_tecnica
    ADD CONSTRAINT uq_visita_org_codigo UNIQUE (organizacao_id, codigo);


--
-- Name: versao_orientacao versao_orientacao_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.versao_orientacao
    ADD CONSTRAINT versao_orientacao_pkey PRIMARY KEY (versao_orientacao_id);


--
-- Name: vinculo_acompanhamento vinculo_acompanhamento_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.vinculo_acompanhamento
    ADD CONSTRAINT vinculo_acompanhamento_pkey PRIMARY KEY (vinculo_id);


--
-- Name: visita_tecnica visita_tecnica_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.visita_tecnica
    ADD CONSTRAINT visita_tecnica_pkey PRIMARY KEY (visita_id);


--
-- Name: avaliacao_agronomica_atividade avaliacao_agronomica_atividade_pkey; Type: CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.avaliacao_agronomica_atividade
    ADD CONSTRAINT avaliacao_agronomica_atividade_pkey PRIMARY KEY (avaliacao_agronomica_id, atividade_id);


--
-- Name: avaliacao_agronomica_posterior avaliacao_agronomica_posterior_pkey; Type: CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.avaliacao_agronomica_posterior
    ADD CONSTRAINT avaliacao_agronomica_posterior_pkey PRIMARY KEY (avaliacao_agronomica_id);


--
-- Name: conferencia_execucao conferencia_execucao_pkey; Type: CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.conferencia_execucao
    ADD CONSTRAINT conferencia_execucao_pkey PRIMARY KEY (conferencia_id);


--
-- Name: evidencia_execucao evidencia_execucao_pkey; Type: CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.evidencia_execucao
    ADD CONSTRAINT evidencia_execucao_pkey PRIMARY KEY (registro_execucao_id, evidencia_id);


--
-- Name: execucao_participante execucao_participante_pkey; Type: CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.execucao_participante
    ADD CONSTRAINT execucao_participante_pkey PRIMARY KEY (registro_execucao_id, participacao_id);


--
-- Name: liberacao_atividade liberacao_atividade_pkey; Type: CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.liberacao_atividade
    ADD CONSTRAINT liberacao_atividade_pkey PRIMARY KEY (liberacao_id);


--
-- Name: registro_execucao registro_execucao_pkey; Type: CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.registro_execucao
    ADD CONSTRAINT registro_execucao_pkey PRIMARY KEY (registro_execucao_id);


--
-- Name: suspensao_atividade suspensao_atividade_pkey; Type: CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.suspensao_atividade
    ADD CONSTRAINT suspensao_atividade_pkey PRIMARY KEY (suspensao_id);


--
-- Name: liberacao_atividade uq_liberacao_ativ_num; Type: CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.liberacao_atividade
    ADD CONSTRAINT uq_liberacao_ativ_num UNIQUE (atividade_id, numero_liberacao);


--
-- Name: conferencia_recebimento conferencia_recebimento_pkey; Type: CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.conferencia_recebimento
    ADD CONSTRAINT conferencia_recebimento_pkey PRIMARY KEY (conferencia_recebimento_id);


--
-- Name: entrega_mudas entrega_mudas_pkey; Type: CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.entrega_mudas
    ADD CONSTRAINT entrega_mudas_pkey PRIMARY KEY (entrega_id);


--
-- Name: fornecedor fornecedor_pkey; Type: CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.fornecedor
    ADD CONSTRAINT fornecedor_pkey PRIMARY KEY (fornecedor_id);


--
-- Name: item_entrega_documento item_entrega_documento_pkey; Type: CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.item_entrega_documento
    ADD CONSTRAINT item_entrega_documento_pkey PRIMARY KEY (item_entrega_id, registro_origem_id);


--
-- Name: item_entrega item_entrega_pkey; Type: CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.item_entrega
    ADD CONSTRAINT item_entrega_pkey PRIMARY KEY (item_entrega_id);


--
-- Name: lote_mudas lote_mudas_pkey; Type: CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.lote_mudas
    ADD CONSTRAINT lote_mudas_pkey PRIMARY KEY (lote_mudas_id);


--
-- Name: registro_origem registro_origem_pkey; Type: CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.registro_origem
    ADD CONSTRAINT registro_origem_pkey PRIMARY KEY (registro_origem_id);


--
-- Name: entrega_mudas uq_entrega_org_codigo; Type: CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.entrega_mudas
    ADD CONSTRAINT uq_entrega_org_codigo UNIQUE (organizacao_id, codigo_entrega);


--
-- Name: lote_mudas uq_lote_fornecedor_codigo; Type: CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.lote_mudas
    ADD CONSTRAINT uq_lote_fornecedor_codigo UNIQUE (fornecedor_id, codigo_lote_fornecedor);


--
-- Name: uso_muda_atividade uso_muda_atividade_pkey; Type: CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.uso_muda_atividade
    ADD CONSTRAINT uso_muda_atividade_pkey PRIMARY KEY (uso_muda_id);


--
-- Name: incorporacao_parecer incorporacao_parecer_pkey; Type: CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.incorporacao_parecer
    ADD CONSTRAINT incorporacao_parecer_pkey PRIMARY KEY (incorporacao_id);


--
-- Name: manifestacao_parecer manifestacao_parecer_pkey; Type: CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.manifestacao_parecer
    ADD CONSTRAINT manifestacao_parecer_pkey PRIMARY KEY (manifestacao_id);


--
-- Name: parecer_solicitacao_vinculo parecer_solicitacao_vinculo_pkey; Type: CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.parecer_solicitacao_vinculo
    ADD CONSTRAINT parecer_solicitacao_vinculo_pkey PRIMARY KEY (parecer_id, solicitacao_parecer_id);


--
-- Name: parecer_veterinario parecer_veterinario_pkey; Type: CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.parecer_veterinario
    ADD CONSTRAINT parecer_veterinario_pkey PRIMARY KEY (parecer_id);


--
-- Name: restricao_veterinaria restricao_veterinaria_pkey; Type: CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.restricao_veterinaria
    ADD CONSTRAINT restricao_veterinaria_pkey PRIMARY KEY (restricao_id);


--
-- Name: solicitacao_parecer_alvo solicitacao_parecer_alvo_pkey; Type: CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.solicitacao_parecer_alvo
    ADD CONSTRAINT solicitacao_parecer_alvo_pkey PRIMARY KEY (alvo_id);


--
-- Name: solicitacao_parecer solicitacao_parecer_pkey; Type: CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.solicitacao_parecer
    ADD CONSTRAINT solicitacao_parecer_pkey PRIMARY KEY (solicitacao_parecer_id);


--
-- Name: manifestacao_parecer uq_manifestacao_parecer_num; Type: CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.manifestacao_parecer
    ADD CONSTRAINT uq_manifestacao_parecer_num UNIQUE (parecer_id, numero_emissao);


--
-- Name: parecer_veterinario uq_parecer_org_codigo; Type: CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.parecer_veterinario
    ADD CONSTRAINT uq_parecer_org_codigo UNIQUE (organizacao_id, codigo);


--
-- Name: solicitacao_parecer uq_sol_parecer_org_cod; Type: CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.solicitacao_parecer
    ADD CONSTRAINT uq_sol_parecer_org_cod UNIQUE (organizacao_id, codigo);


--
-- Name: complemento_solicitacao complemento_solicitacao_pkey; Type: CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.complemento_solicitacao
    ADD CONSTRAINT complemento_solicitacao_pkey PRIMARY KEY (complemento_id);


--
-- Name: decisao_atendimento decisao_atendimento_pkey; Type: CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.decisao_atendimento
    ADD CONSTRAINT decisao_atendimento_pkey PRIMARY KEY (decisao_id);


--
-- Name: encaminhamento_atendimento encaminhamento_atendimento_pkey; Type: CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.encaminhamento_atendimento
    ADD CONSTRAINT encaminhamento_atendimento_pkey PRIMARY KEY (encaminhamento_id);


--
-- Name: providencia_protetiva_urgente providencia_protetiva_urgente_pkey; Type: CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.providencia_protetiva_urgente
    ADD CONSTRAINT providencia_protetiva_urgente_pkey PRIMARY KEY (providencia_id);


--
-- Name: solicitacao_atendimento solicitacao_atendimento_pkey; Type: CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.solicitacao_atendimento
    ADD CONSTRAINT solicitacao_atendimento_pkey PRIMARY KEY (solicitacao_id);


--
-- Name: triagem_atendimento triagem_atendimento_pkey; Type: CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.triagem_atendimento
    ADD CONSTRAINT triagem_atendimento_pkey PRIMARY KEY (triagem_id);


--
-- Name: solicitacao_atendimento uq_solicitacao_org_codigo; Type: CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.solicitacao_atendimento
    ADD CONSTRAINT uq_solicitacao_org_codigo UNIQUE (organizacao_id, codigo);


--
-- Name: idx_area_unidade; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX idx_area_unidade ON core.area_manejo USING btree (unidade_id);


--
-- Name: idx_ativ_lote; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX idx_ativ_lote ON core.atividade_manejo USING btree (lote_animal_id) WHERE (lote_animal_id IS NOT NULL);


--
-- Name: idx_ativ_org_uni_status; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX idx_ativ_org_uni_status ON core.atividade_manejo USING btree (organizacao_id, unidade_id, status);


--
-- Name: idx_evid_org_uni; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX idx_evid_org_uni ON core.documento_evidencia USING btree (organizacao_id, unidade_id);


--
-- Name: idx_lote_org_unidade; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX idx_lote_org_unidade ON core.lote_animal USING btree (organizacao_id, unidade_id);


--
-- Name: idx_ocor_org_uni_status; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX idx_ocor_org_uni_status ON core.ocorrencia_campo USING btree (organizacao_id, unidade_id, status);


--
-- Name: idx_part_org_pessoa_status; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX idx_part_org_pessoa_status ON core.participacao_organizacional USING btree (pessoa_id, organizacao_id, status);


--
-- Name: idx_part_uni_unidade; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX idx_part_uni_unidade ON core.participacao_unidade USING btree (unidade_id, participacao_id);


--
-- Name: idx_versao_ori_org_uni_status; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX idx_versao_ori_org_uni_status ON core.versao_orientacao USING btree (organizacao_id, unidade_id, status);


--
-- Name: idx_vinculo_org_unidade; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX idx_vinculo_org_unidade ON core.vinculo_acompanhamento USING btree (organizacao_id, unidade_id, status);


--
-- Name: idx_visita_org_uni_status; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX idx_visita_org_uni_status ON core.visita_tecnica USING btree (organizacao_id, unidade_id, status);


--
-- Name: uq_representante_produtor_vigente; Type: INDEX; Schema: core; Owner: -
--

CREATE UNIQUE INDEX uq_representante_produtor_vigente ON core.participacao_unidade USING btree (unidade_id) WHERE ((representante_produtor = true) AND (data_fim IS NULL));


--
-- Name: uq_vinculo_vigente_org_unidade; Type: INDEX; Schema: core; Owner: -
--

CREATE UNIQUE INDEX uq_vinculo_vigente_org_unidade ON core.vinculo_acompanhamento USING btree (organizacao_id, unidade_id) WHERE ((status)::text = ANY ((ARRAY['em_admissao'::character varying, 'ativo'::character varying, 'suspenso'::character varying])::text[]));


--
-- Name: idx_p06_aval_org_uni; Type: INDEX; Schema: p06_operacao; Owner: -
--

CREATE INDEX idx_p06_aval_org_uni ON p06_operacao.avaliacao_agronomica_posterior USING btree (organizacao_id, unidade_id);


--
-- Name: idx_p06_conf_atividade; Type: INDEX; Schema: p06_operacao; Owner: -
--

CREATE INDEX idx_p06_conf_atividade ON p06_operacao.conferencia_execucao USING btree (atividade_id, registro_execucao_id);


--
-- Name: idx_p06_exec_atividade; Type: INDEX; Schema: p06_operacao; Owner: -
--

CREATE INDEX idx_p06_exec_atividade ON p06_operacao.registro_execucao USING btree (atividade_id, liberacao_id);


--
-- Name: idx_p06_lib_atividade; Type: INDEX; Schema: p06_operacao; Owner: -
--

CREATE INDEX idx_p06_lib_atividade ON p06_operacao.liberacao_atividade USING btree (atividade_id, vigente);


--
-- Name: idx_p06_susp_atividade; Type: INDEX; Schema: p06_operacao; Owner: -
--

CREATE INDEX idx_p06_susp_atividade ON p06_operacao.suspensao_atividade USING btree (atividade_id);


--
-- Name: idx_p12_conf_entrega; Type: INDEX; Schema: p12_mudas; Owner: -
--

CREATE INDEX idx_p12_conf_entrega ON p12_mudas.conferencia_recebimento USING btree (entrega_id, item_entrega_id);


--
-- Name: idx_p12_entrega_org_uni; Type: INDEX; Schema: p12_mudas; Owner: -
--

CREATE INDEX idx_p12_entrega_org_uni ON p12_mudas.entrega_mudas USING btree (organizacao_id, unidade_id, data_chegada);


--
-- Name: idx_p12_forn_org; Type: INDEX; Schema: p12_mudas; Owner: -
--

CREATE INDEX idx_p12_forn_org ON p12_mudas.fornecedor USING btree (organizacao_id);


--
-- Name: idx_p12_item_entrega; Type: INDEX; Schema: p12_mudas; Owner: -
--

CREATE INDEX idx_p12_item_entrega ON p12_mudas.item_entrega USING btree (entrega_id, situacao_conferencia);


--
-- Name: idx_p12_uso_item_ativ; Type: INDEX; Schema: p12_mudas; Owner: -
--

CREATE INDEX idx_p12_uso_item_ativ ON p12_mudas.uso_muda_atividade USING btree (item_entrega_id, atividade_id);


--
-- Name: idx_p14_incorp_manif; Type: INDEX; Schema: p14_veterinario; Owner: -
--

CREATE INDEX idx_p14_incorp_manif ON p14_veterinario.incorporacao_parecer USING btree (manifestacao_id);


--
-- Name: idx_p14_manif_parecer; Type: INDEX; Schema: p14_veterinario; Owner: -
--

CREATE INDEX idx_p14_manif_parecer ON p14_veterinario.manifestacao_parecer USING btree (parecer_id, vigente);


--
-- Name: idx_p14_par_org_uni; Type: INDEX; Schema: p14_veterinario; Owner: -
--

CREATE INDEX idx_p14_par_org_uni ON p14_veterinario.parecer_veterinario USING btree (organizacao_id, unidade_id);


--
-- Name: idx_p14_rest_lote_status; Type: INDEX; Schema: p14_veterinario; Owner: -
--

CREATE INDEX idx_p14_rest_lote_status ON p14_veterinario.restricao_veterinaria USING btree (lote_animal_id, status);


--
-- Name: idx_p14_sol_org_uni; Type: INDEX; Schema: p14_veterinario; Owner: -
--

CREATE INDEX idx_p14_sol_org_uni ON p14_veterinario.solicitacao_parecer USING btree (organizacao_id, unidade_id, status);


--
-- Name: idx_p16_comp_sol; Type: INDEX; Schema: p16_solicitacoes; Owner: -
--

CREATE INDEX idx_p16_comp_sol ON p16_solicitacoes.complemento_solicitacao USING btree (solicitacao_id);


--
-- Name: idx_p16_dec_sol; Type: INDEX; Schema: p16_solicitacoes; Owner: -
--

CREATE INDEX idx_p16_dec_sol ON p16_solicitacoes.decisao_atendimento USING btree (solicitacao_id);


--
-- Name: idx_p16_enc_sol; Type: INDEX; Schema: p16_solicitacoes; Owner: -
--

CREATE INDEX idx_p16_enc_sol ON p16_solicitacoes.encaminhamento_atendimento USING btree (solicitacao_id, decisao_id);


--
-- Name: idx_p16_prov_sol; Type: INDEX; Schema: p16_solicitacoes; Owner: -
--

CREATE INDEX idx_p16_prov_sol ON p16_solicitacoes.providencia_protetiva_urgente USING btree (solicitacao_id);


--
-- Name: idx_p16_sol_org_uni_status; Type: INDEX; Schema: p16_solicitacoes; Owner: -
--

CREATE INDEX idx_p16_sol_org_uni_status ON p16_solicitacoes.solicitacao_atendimento USING btree (organizacao_id, unidade_id, status);


--
-- Name: idx_p16_sol_ref; Type: INDEX; Schema: p16_solicitacoes; Owner: -
--

CREATE INDEX idx_p16_sol_ref ON p16_solicitacoes.solicitacao_atendimento USING btree (solicitacao_referencia_id) WHERE (solicitacao_referencia_id IS NOT NULL);


--
-- Name: idx_p16_tri_sol; Type: INDEX; Schema: p16_solicitacoes; Owner: -
--

CREATE INDEX idx_p16_tri_sol ON p16_solicitacoes.triagem_atendimento USING btree (solicitacao_id);


--
-- Name: uq_triagem_vigente_por_solicitacao; Type: INDEX; Schema: p16_solicitacoes; Owner: -
--

CREATE UNIQUE INDEX uq_triagem_vigente_por_solicitacao ON p16_solicitacoes.triagem_atendimento USING btree (solicitacao_id) WHERE (vigente = true);


--
-- Name: atividade_manejo trg_validar_transicao_atividade; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER trg_validar_transicao_atividade BEFORE UPDATE ON core.atividade_manejo FOR EACH ROW EXECUTE FUNCTION p06_operacao.fn_validar_transicao_atividade();


--
-- Name: conferencia_execucao trg_validar_conferencia_execucao; Type: TRIGGER; Schema: p06_operacao; Owner: -
--

CREATE TRIGGER trg_validar_conferencia_execucao BEFORE INSERT ON p06_operacao.conferencia_execucao FOR EACH ROW EXECUTE FUNCTION p06_operacao.fn_validar_conferencia_execucao();


--
-- Name: liberacao_atividade trg_validar_liberacao_atividade; Type: TRIGGER; Schema: p06_operacao; Owner: -
--

CREATE TRIGGER trg_validar_liberacao_atividade BEFORE INSERT ON p06_operacao.liberacao_atividade FOR EACH ROW EXECUTE FUNCTION p06_operacao.fn_validar_liberacao_atividade();


--
-- Name: registro_execucao trg_validar_registro_execucao; Type: TRIGGER; Schema: p06_operacao; Owner: -
--

CREATE TRIGGER trg_validar_registro_execucao BEFORE INSERT ON p06_operacao.registro_execucao FOR EACH ROW EXECUTE FUNCTION p06_operacao.fn_validar_registro_execucao();


--
-- Name: conferencia_recebimento trg_validar_conferencia_recebimento; Type: TRIGGER; Schema: p12_mudas; Owner: -
--

CREATE TRIGGER trg_validar_conferencia_recebimento BEFORE INSERT OR UPDATE ON p12_mudas.conferencia_recebimento FOR EACH ROW EXECUTE FUNCTION p12_mudas.fn_validar_conferencia_recebimento();


--
-- Name: uso_muda_atividade trg_validar_uso_muda; Type: TRIGGER; Schema: p12_mudas; Owner: -
--

CREATE TRIGGER trg_validar_uso_muda BEFORE INSERT OR UPDATE ON p12_mudas.uso_muda_atividade FOR EACH ROW EXECUTE FUNCTION p12_mudas.fn_validar_uso_muda();


--
-- Name: manifestacao_parecer trg_impedir_alteracao_manifestacao; Type: TRIGGER; Schema: p14_veterinario; Owner: -
--

CREATE TRIGGER trg_impedir_alteracao_manifestacao BEFORE DELETE OR UPDATE ON p14_veterinario.manifestacao_parecer FOR EACH ROW EXECUTE FUNCTION p14_veterinario.fn_impedir_alteracao_manifestacao();


--
-- Name: decisao_atendimento trg_validar_decisao_atendimento; Type: TRIGGER; Schema: p16_solicitacoes; Owner: -
--

CREATE TRIGGER trg_validar_decisao_atendimento BEFORE INSERT ON p16_solicitacoes.decisao_atendimento FOR EACH ROW EXECUTE FUNCTION p16_solicitacoes.fn_validar_decisao_atendimento();


--
-- Name: solicitacao_atendimento trg_validar_solicitacao; Type: TRIGGER; Schema: p16_solicitacoes; Owner: -
--

CREATE TRIGGER trg_validar_solicitacao BEFORE INSERT OR UPDATE ON p16_solicitacoes.solicitacao_atendimento FOR EACH ROW EXECUTE FUNCTION p16_solicitacoes.fn_validar_solicitacao();


--
-- Name: area_manejo area_manejo_unidade_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.area_manejo
    ADD CONSTRAINT area_manejo_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: atividade_manejo atividade_manejo_area_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.atividade_manejo
    ADD CONSTRAINT atividade_manejo_area_id_fkey FOREIGN KEY (area_id) REFERENCES core.area_manejo(area_id);


--
-- Name: atividade_manejo atividade_manejo_atividade_antecedente_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.atividade_manejo
    ADD CONSTRAINT atividade_manejo_atividade_antecedente_id_fkey FOREIGN KEY (atividade_antecedente_id) REFERENCES core.atividade_manejo(atividade_id);


--
-- Name: atividade_manejo atividade_manejo_cancelado_por_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.atividade_manejo
    ADD CONSTRAINT atividade_manejo_cancelado_por_id_fkey FOREIGN KEY (cancelado_por_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: atividade_manejo atividade_manejo_lote_animal_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.atividade_manejo
    ADD CONSTRAINT atividade_manejo_lote_animal_id_fkey FOREIGN KEY (lote_animal_id) REFERENCES core.lote_animal(lote_animal_id);


--
-- Name: atividade_manejo atividade_manejo_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.atividade_manejo
    ADD CONSTRAINT atividade_manejo_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: atividade_manejo atividade_manejo_responsavel_principal_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.atividade_manejo
    ADD CONSTRAINT atividade_manejo_responsavel_principal_id_fkey FOREIGN KEY (responsavel_principal_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: atividade_manejo atividade_manejo_unidade_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.atividade_manejo
    ADD CONSTRAINT atividade_manejo_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: atividade_manejo atividade_manejo_versao_orientacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.atividade_manejo
    ADD CONSTRAINT atividade_manejo_versao_orientacao_id_fkey FOREIGN KEY (versao_orientacao_id) REFERENCES core.versao_orientacao(versao_orientacao_id);


--
-- Name: documento_evidencia documento_evidencia_autor_pessoa_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.documento_evidencia
    ADD CONSTRAINT documento_evidencia_autor_pessoa_id_fkey FOREIGN KEY (autor_pessoa_id) REFERENCES core.pessoa(pessoa_id);


--
-- Name: documento_evidencia documento_evidencia_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.documento_evidencia
    ADD CONSTRAINT documento_evidencia_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: documento_evidencia documento_evidencia_registrador_participacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.documento_evidencia
    ADD CONSTRAINT documento_evidencia_registrador_participacao_id_fkey FOREIGN KEY (registrador_participacao_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: documento_evidencia documento_evidencia_unidade_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.documento_evidencia
    ADD CONSTRAINT documento_evidencia_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: lote_animal lote_animal_area_atual_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.lote_animal
    ADD CONSTRAINT lote_animal_area_atual_id_fkey FOREIGN KEY (area_atual_id) REFERENCES core.area_manejo(area_id);


--
-- Name: lote_animal lote_animal_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.lote_animal
    ADD CONSTRAINT lote_animal_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: lote_animal lote_animal_unidade_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.lote_animal
    ADD CONSTRAINT lote_animal_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: ocorrencia_campo ocorrencia_campo_area_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.ocorrencia_campo
    ADD CONSTRAINT ocorrencia_campo_area_id_fkey FOREIGN KEY (area_id) REFERENCES core.area_manejo(area_id);


--
-- Name: ocorrencia_campo ocorrencia_campo_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.ocorrencia_campo
    ADD CONSTRAINT ocorrencia_campo_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: ocorrencia_campo ocorrencia_campo_registrador_participacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.ocorrencia_campo
    ADD CONSTRAINT ocorrencia_campo_registrador_participacao_id_fkey FOREIGN KEY (registrador_participacao_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: ocorrencia_campo ocorrencia_campo_relator_pessoa_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.ocorrencia_campo
    ADD CONSTRAINT ocorrencia_campo_relator_pessoa_id_fkey FOREIGN KEY (relator_pessoa_id) REFERENCES core.pessoa(pessoa_id);


--
-- Name: ocorrencia_campo ocorrencia_campo_responsavel_analise_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.ocorrencia_campo
    ADD CONSTRAINT ocorrencia_campo_responsavel_analise_id_fkey FOREIGN KEY (responsavel_analise_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: ocorrencia_campo ocorrencia_campo_unidade_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.ocorrencia_campo
    ADD CONSTRAINT ocorrencia_campo_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: participacao_organizacional participacao_organizacional_autorizado_por_pessoa_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.participacao_organizacional
    ADD CONSTRAINT participacao_organizacional_autorizado_por_pessoa_id_fkey FOREIGN KEY (autorizado_por_pessoa_id) REFERENCES core.pessoa(pessoa_id);


--
-- Name: participacao_organizacional participacao_organizacional_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.participacao_organizacional
    ADD CONSTRAINT participacao_organizacional_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: participacao_organizacional participacao_organizacional_pessoa_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.participacao_organizacional
    ADD CONSTRAINT participacao_organizacional_pessoa_id_fkey FOREIGN KEY (pessoa_id) REFERENCES core.pessoa(pessoa_id);


--
-- Name: participacao_unidade participacao_unidade_participacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.participacao_unidade
    ADD CONSTRAINT participacao_unidade_participacao_id_fkey FOREIGN KEY (participacao_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: participacao_unidade participacao_unidade_unidade_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.participacao_unidade
    ADD CONSTRAINT participacao_unidade_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: versao_orientacao versao_orientacao_area_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.versao_orientacao
    ADD CONSTRAINT versao_orientacao_area_id_fkey FOREIGN KEY (area_id) REFERENCES core.area_manejo(area_id);


--
-- Name: versao_orientacao versao_orientacao_autor_participacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.versao_orientacao
    ADD CONSTRAINT versao_orientacao_autor_participacao_id_fkey FOREIGN KEY (autor_participacao_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: versao_orientacao versao_orientacao_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.versao_orientacao
    ADD CONSTRAINT versao_orientacao_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: versao_orientacao versao_orientacao_unidade_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.versao_orientacao
    ADD CONSTRAINT versao_orientacao_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: versao_orientacao versao_orientacao_validador_participacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.versao_orientacao
    ADD CONSTRAINT versao_orientacao_validador_participacao_id_fkey FOREIGN KEY (validador_participacao_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: versao_orientacao versao_orientacao_versao_anterior_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.versao_orientacao
    ADD CONSTRAINT versao_orientacao_versao_anterior_id_fkey FOREIGN KEY (versao_anterior_id) REFERENCES core.versao_orientacao(versao_orientacao_id);


--
-- Name: vinculo_acompanhamento vinculo_acompanhamento_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.vinculo_acompanhamento
    ADD CONSTRAINT vinculo_acompanhamento_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: vinculo_acompanhamento vinculo_acompanhamento_unidade_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.vinculo_acompanhamento
    ADD CONSTRAINT vinculo_acompanhamento_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: vinculo_acompanhamento vinculo_acompanhamento_vinculo_anterior_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.vinculo_acompanhamento
    ADD CONSTRAINT vinculo_acompanhamento_vinculo_anterior_id_fkey FOREIGN KEY (vinculo_anterior_id) REFERENCES core.vinculo_acompanhamento(vinculo_id);


--
-- Name: visita_tecnica visita_tecnica_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.visita_tecnica
    ADD CONSTRAINT visita_tecnica_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: visita_tecnica visita_tecnica_tecnico_responsavel_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.visita_tecnica
    ADD CONSTRAINT visita_tecnica_tecnico_responsavel_id_fkey FOREIGN KEY (tecnico_responsavel_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: visita_tecnica visita_tecnica_unidade_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.visita_tecnica
    ADD CONSTRAINT visita_tecnica_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: avaliacao_agronomica_atividade avaliacao_agronomica_atividade_atividade_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.avaliacao_agronomica_atividade
    ADD CONSTRAINT avaliacao_agronomica_atividade_atividade_id_fkey FOREIGN KEY (atividade_id) REFERENCES core.atividade_manejo(atividade_id);


--
-- Name: avaliacao_agronomica_atividade avaliacao_agronomica_atividade_avaliacao_agronomica_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.avaliacao_agronomica_atividade
    ADD CONSTRAINT avaliacao_agronomica_atividade_avaliacao_agronomica_id_fkey FOREIGN KEY (avaliacao_agronomica_id) REFERENCES p06_operacao.avaliacao_agronomica_posterior(avaliacao_agronomica_id);


--
-- Name: avaliacao_agronomica_posterior avaliacao_agronomica_posterior_area_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.avaliacao_agronomica_posterior
    ADD CONSTRAINT avaliacao_agronomica_posterior_area_id_fkey FOREIGN KEY (area_id) REFERENCES core.area_manejo(area_id);


--
-- Name: avaliacao_agronomica_posterior avaliacao_agronomica_posterior_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.avaliacao_agronomica_posterior
    ADD CONSTRAINT avaliacao_agronomica_posterior_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: avaliacao_agronomica_posterior avaliacao_agronomica_posterior_responsavel_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.avaliacao_agronomica_posterior
    ADD CONSTRAINT avaliacao_agronomica_posterior_responsavel_id_fkey FOREIGN KEY (responsavel_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: avaliacao_agronomica_posterior avaliacao_agronomica_posterior_unidade_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.avaliacao_agronomica_posterior
    ADD CONSTRAINT avaliacao_agronomica_posterior_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: conferencia_execucao conferencia_execucao_atividade_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.conferencia_execucao
    ADD CONSTRAINT conferencia_execucao_atividade_id_fkey FOREIGN KEY (atividade_id) REFERENCES core.atividade_manejo(atividade_id);


--
-- Name: conferencia_execucao conferencia_execucao_conferente_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.conferencia_execucao
    ADD CONSTRAINT conferencia_execucao_conferente_id_fkey FOREIGN KEY (conferente_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: conferencia_execucao conferencia_execucao_parecer_rt_participacao_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.conferencia_execucao
    ADD CONSTRAINT conferencia_execucao_parecer_rt_participacao_id_fkey FOREIGN KEY (parecer_rt_participacao_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: conferencia_execucao conferencia_execucao_registro_execucao_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.conferencia_execucao
    ADD CONSTRAINT conferencia_execucao_registro_execucao_id_fkey FOREIGN KEY (registro_execucao_id) REFERENCES p06_operacao.registro_execucao(registro_execucao_id);


--
-- Name: evidencia_execucao evidencia_execucao_evidencia_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.evidencia_execucao
    ADD CONSTRAINT evidencia_execucao_evidencia_id_fkey FOREIGN KEY (evidencia_id) REFERENCES core.documento_evidencia(evidencia_id);


--
-- Name: evidencia_execucao evidencia_execucao_registro_execucao_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.evidencia_execucao
    ADD CONSTRAINT evidencia_execucao_registro_execucao_id_fkey FOREIGN KEY (registro_execucao_id) REFERENCES p06_operacao.registro_execucao(registro_execucao_id);


--
-- Name: execucao_participante execucao_participante_participacao_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.execucao_participante
    ADD CONSTRAINT execucao_participante_participacao_id_fkey FOREIGN KEY (participacao_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: execucao_participante execucao_participante_registro_execucao_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.execucao_participante
    ADD CONSTRAINT execucao_participante_registro_execucao_id_fkey FOREIGN KEY (registro_execucao_id) REFERENCES p06_operacao.registro_execucao(registro_execucao_id);


--
-- Name: liberacao_atividade liberacao_atividade_atividade_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.liberacao_atividade
    ADD CONSTRAINT liberacao_atividade_atividade_id_fkey FOREIGN KEY (atividade_id) REFERENCES core.atividade_manejo(atividade_id);


--
-- Name: liberacao_atividade liberacao_atividade_gestor_liberador_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.liberacao_atividade
    ADD CONSTRAINT liberacao_atividade_gestor_liberador_id_fkey FOREIGN KEY (gestor_liberador_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: liberacao_atividade liberacao_atividade_tecnico_verificador_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.liberacao_atividade
    ADD CONSTRAINT liberacao_atividade_tecnico_verificador_id_fkey FOREIGN KEY (tecnico_verificador_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: liberacao_atividade liberacao_atividade_versao_orientacao_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.liberacao_atividade
    ADD CONSTRAINT liberacao_atividade_versao_orientacao_id_fkey FOREIGN KEY (versao_orientacao_id) REFERENCES core.versao_orientacao(versao_orientacao_id);


--
-- Name: registro_execucao registro_execucao_atividade_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.registro_execucao
    ADD CONSTRAINT registro_execucao_atividade_id_fkey FOREIGN KEY (atividade_id) REFERENCES core.atividade_manejo(atividade_id);


--
-- Name: registro_execucao registro_execucao_executor_principal_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.registro_execucao
    ADD CONSTRAINT registro_execucao_executor_principal_id_fkey FOREIGN KEY (executor_principal_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: registro_execucao registro_execucao_informante_pessoa_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.registro_execucao
    ADD CONSTRAINT registro_execucao_informante_pessoa_id_fkey FOREIGN KEY (informante_pessoa_id) REFERENCES core.pessoa(pessoa_id);


--
-- Name: registro_execucao registro_execucao_liberacao_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.registro_execucao
    ADD CONSTRAINT registro_execucao_liberacao_id_fkey FOREIGN KEY (liberacao_id) REFERENCES p06_operacao.liberacao_atividade(liberacao_id);


--
-- Name: registro_execucao registro_execucao_registrador_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.registro_execucao
    ADD CONSTRAINT registro_execucao_registrador_id_fkey FOREIGN KEY (registrador_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: registro_execucao registro_execucao_versao_orientacao_usada_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.registro_execucao
    ADD CONSTRAINT registro_execucao_versao_orientacao_usada_id_fkey FOREIGN KEY (versao_orientacao_usada_id) REFERENCES core.versao_orientacao(versao_orientacao_id);


--
-- Name: suspensao_atividade suspensao_atividade_atividade_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.suspensao_atividade
    ADD CONSTRAINT suspensao_atividade_atividade_id_fkey FOREIGN KEY (atividade_id) REFERENCES core.atividade_manejo(atividade_id);


--
-- Name: suspensao_atividade suspensao_atividade_autor_participacao_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.suspensao_atividade
    ADD CONSTRAINT suspensao_atividade_autor_participacao_id_fkey FOREIGN KEY (autor_participacao_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: suspensao_atividade suspensao_atividade_ocorrencia_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.suspensao_atividade
    ADD CONSTRAINT suspensao_atividade_ocorrencia_id_fkey FOREIGN KEY (ocorrencia_id) REFERENCES core.ocorrencia_campo(ocorrencia_id);


--
-- Name: suspensao_atividade suspensao_atividade_registro_execucao_id_fkey; Type: FK CONSTRAINT; Schema: p06_operacao; Owner: -
--

ALTER TABLE ONLY p06_operacao.suspensao_atividade
    ADD CONSTRAINT suspensao_atividade_registro_execucao_id_fkey FOREIGN KEY (registro_execucao_id) REFERENCES p06_operacao.registro_execucao(registro_execucao_id);


--
-- Name: conferencia_recebimento conferencia_recebimento_conferente_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.conferencia_recebimento
    ADD CONSTRAINT conferencia_recebimento_conferente_id_fkey FOREIGN KEY (conferente_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: conferencia_recebimento conferencia_recebimento_entrega_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.conferencia_recebimento
    ADD CONSTRAINT conferencia_recebimento_entrega_id_fkey FOREIGN KEY (entrega_id) REFERENCES p12_mudas.entrega_mudas(entrega_id);


--
-- Name: conferencia_recebimento conferencia_recebimento_item_entrega_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.conferencia_recebimento
    ADD CONSTRAINT conferencia_recebimento_item_entrega_id_fkey FOREIGN KEY (item_entrega_id) REFERENCES p12_mudas.item_entrega(item_entrega_id);


--
-- Name: conferencia_recebimento conferencia_recebimento_ocorrencia_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.conferencia_recebimento
    ADD CONSTRAINT conferencia_recebimento_ocorrencia_id_fkey FOREIGN KEY (ocorrencia_id) REFERENCES core.ocorrencia_campo(ocorrencia_id);


--
-- Name: conferencia_recebimento conferencia_recebimento_rt_participacao_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.conferencia_recebimento
    ADD CONSTRAINT conferencia_recebimento_rt_participacao_id_fkey FOREIGN KEY (rt_participacao_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: entrega_mudas entrega_mudas_fornecedor_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.entrega_mudas
    ADD CONSTRAINT entrega_mudas_fornecedor_id_fkey FOREIGN KEY (fornecedor_id) REFERENCES p12_mudas.fornecedor(fornecedor_id);


--
-- Name: entrega_mudas entrega_mudas_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.entrega_mudas
    ADD CONSTRAINT entrega_mudas_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: entrega_mudas entrega_mudas_recebedor_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.entrega_mudas
    ADD CONSTRAINT entrega_mudas_recebedor_id_fkey FOREIGN KEY (recebedor_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: entrega_mudas entrega_mudas_unidade_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.entrega_mudas
    ADD CONSTRAINT entrega_mudas_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: fornecedor fornecedor_contato_pessoa_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.fornecedor
    ADD CONSTRAINT fornecedor_contato_pessoa_id_fkey FOREIGN KEY (contato_pessoa_id) REFERENCES core.pessoa(pessoa_id);


--
-- Name: fornecedor fornecedor_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.fornecedor
    ADD CONSTRAINT fornecedor_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: item_entrega_documento item_entrega_documento_item_entrega_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.item_entrega_documento
    ADD CONSTRAINT item_entrega_documento_item_entrega_id_fkey FOREIGN KEY (item_entrega_id) REFERENCES p12_mudas.item_entrega(item_entrega_id);


--
-- Name: item_entrega_documento item_entrega_documento_registro_origem_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.item_entrega_documento
    ADD CONSTRAINT item_entrega_documento_registro_origem_id_fkey FOREIGN KEY (registro_origem_id) REFERENCES p12_mudas.registro_origem(registro_origem_id);


--
-- Name: item_entrega item_entrega_entrega_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.item_entrega
    ADD CONSTRAINT item_entrega_entrega_id_fkey FOREIGN KEY (entrega_id) REFERENCES p12_mudas.entrega_mudas(entrega_id);


--
-- Name: item_entrega item_entrega_lote_mudas_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.item_entrega
    ADD CONSTRAINT item_entrega_lote_mudas_id_fkey FOREIGN KEY (lote_mudas_id) REFERENCES p12_mudas.lote_mudas(lote_mudas_id);


--
-- Name: lote_mudas lote_mudas_fornecedor_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.lote_mudas
    ADD CONSTRAINT lote_mudas_fornecedor_id_fkey FOREIGN KEY (fornecedor_id) REFERENCES p12_mudas.fornecedor(fornecedor_id);


--
-- Name: registro_origem registro_origem_informante_pessoa_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.registro_origem
    ADD CONSTRAINT registro_origem_informante_pessoa_id_fkey FOREIGN KEY (informante_pessoa_id) REFERENCES core.pessoa(pessoa_id);


--
-- Name: registro_origem registro_origem_lote_mudas_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.registro_origem
    ADD CONSTRAINT registro_origem_lote_mudas_id_fkey FOREIGN KEY (lote_mudas_id) REFERENCES p12_mudas.lote_mudas(lote_mudas_id);


--
-- Name: registro_origem registro_origem_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.registro_origem
    ADD CONSTRAINT registro_origem_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: registro_origem registro_origem_registrador_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.registro_origem
    ADD CONSTRAINT registro_origem_registrador_id_fkey FOREIGN KEY (registrador_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: uso_muda_atividade uso_muda_atividade_area_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.uso_muda_atividade
    ADD CONSTRAINT uso_muda_atividade_area_id_fkey FOREIGN KEY (area_id) REFERENCES core.area_manejo(area_id);


--
-- Name: uso_muda_atividade uso_muda_atividade_atividade_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.uso_muda_atividade
    ADD CONSTRAINT uso_muda_atividade_atividade_id_fkey FOREIGN KEY (atividade_id) REFERENCES core.atividade_manejo(atividade_id);


--
-- Name: uso_muda_atividade uso_muda_atividade_item_entrega_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.uso_muda_atividade
    ADD CONSTRAINT uso_muda_atividade_item_entrega_id_fkey FOREIGN KEY (item_entrega_id) REFERENCES p12_mudas.item_entrega(item_entrega_id);


--
-- Name: uso_muda_atividade uso_muda_atividade_registrador_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.uso_muda_atividade
    ADD CONSTRAINT uso_muda_atividade_registrador_id_fkey FOREIGN KEY (registrador_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: uso_muda_atividade uso_muda_atividade_registro_execucao_id_fkey; Type: FK CONSTRAINT; Schema: p12_mudas; Owner: -
--

ALTER TABLE ONLY p12_mudas.uso_muda_atividade
    ADD CONSTRAINT uso_muda_atividade_registro_execucao_id_fkey FOREIGN KEY (registro_execucao_id) REFERENCES p06_operacao.registro_execucao(registro_execucao_id);


--
-- Name: incorporacao_parecer incorporacao_parecer_atividade_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.incorporacao_parecer
    ADD CONSTRAINT incorporacao_parecer_atividade_id_fkey FOREIGN KEY (atividade_id) REFERENCES core.atividade_manejo(atividade_id);


--
-- Name: incorporacao_parecer incorporacao_parecer_incorporado_por_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.incorporacao_parecer
    ADD CONSTRAINT incorporacao_parecer_incorporado_por_id_fkey FOREIGN KEY (incorporado_por_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: incorporacao_parecer incorporacao_parecer_manifestacao_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.incorporacao_parecer
    ADD CONSTRAINT incorporacao_parecer_manifestacao_id_fkey FOREIGN KEY (manifestacao_id) REFERENCES p14_veterinario.manifestacao_parecer(manifestacao_id);


--
-- Name: incorporacao_parecer incorporacao_parecer_versao_orientacao_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.incorporacao_parecer
    ADD CONSTRAINT incorporacao_parecer_versao_orientacao_id_fkey FOREIGN KEY (versao_orientacao_id) REFERENCES core.versao_orientacao(versao_orientacao_id);


--
-- Name: manifestacao_parecer manifestacao_parecer_manifestacao_anterior_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.manifestacao_parecer
    ADD CONSTRAINT manifestacao_parecer_manifestacao_anterior_id_fkey FOREIGN KEY (manifestacao_anterior_id) REFERENCES p14_veterinario.manifestacao_parecer(manifestacao_id);


--
-- Name: manifestacao_parecer manifestacao_parecer_parecer_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.manifestacao_parecer
    ADD CONSTRAINT manifestacao_parecer_parecer_id_fkey FOREIGN KEY (parecer_id) REFERENCES p14_veterinario.parecer_veterinario(parecer_id);


--
-- Name: manifestacao_parecer manifestacao_parecer_registrador_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.manifestacao_parecer
    ADD CONSTRAINT manifestacao_parecer_registrador_id_fkey FOREIGN KEY (registrador_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: parecer_solicitacao_vinculo parecer_solicitacao_vinculo_parecer_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.parecer_solicitacao_vinculo
    ADD CONSTRAINT parecer_solicitacao_vinculo_parecer_id_fkey FOREIGN KEY (parecer_id) REFERENCES p14_veterinario.parecer_veterinario(parecer_id);


--
-- Name: parecer_solicitacao_vinculo parecer_solicitacao_vinculo_solicitacao_parecer_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.parecer_solicitacao_vinculo
    ADD CONSTRAINT parecer_solicitacao_vinculo_solicitacao_parecer_id_fkey FOREIGN KEY (solicitacao_parecer_id) REFERENCES p14_veterinario.solicitacao_parecer(solicitacao_parecer_id);


--
-- Name: parecer_veterinario parecer_veterinario_autora_profissional_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.parecer_veterinario
    ADD CONSTRAINT parecer_veterinario_autora_profissional_id_fkey FOREIGN KEY (autora_profissional_id) REFERENCES core.pessoa(pessoa_id);


--
-- Name: parecer_veterinario parecer_veterinario_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.parecer_veterinario
    ADD CONSTRAINT parecer_veterinario_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: parecer_veterinario parecer_veterinario_unidade_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.parecer_veterinario
    ADD CONSTRAINT parecer_veterinario_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: restricao_veterinaria restricao_veterinaria_confirmado_por_profissional_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.restricao_veterinaria
    ADD CONSTRAINT restricao_veterinaria_confirmado_por_profissional_id_fkey FOREIGN KEY (confirmado_por_profissional_id) REFERENCES core.pessoa(pessoa_id);


--
-- Name: restricao_veterinaria restricao_veterinaria_lote_animal_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.restricao_veterinaria
    ADD CONSTRAINT restricao_veterinaria_lote_animal_id_fkey FOREIGN KEY (lote_animal_id) REFERENCES core.lote_animal(lote_animal_id);


--
-- Name: restricao_veterinaria restricao_veterinaria_manifestacao_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.restricao_veterinaria
    ADD CONSTRAINT restricao_veterinaria_manifestacao_id_fkey FOREIGN KEY (manifestacao_id) REFERENCES p14_veterinario.manifestacao_parecer(manifestacao_id);


--
-- Name: restricao_veterinaria restricao_veterinaria_registrador_cessacao_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.restricao_veterinaria
    ADD CONSTRAINT restricao_veterinaria_registrador_cessacao_id_fkey FOREIGN KEY (registrador_cessacao_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: solicitacao_parecer_alvo solicitacao_parecer_alvo_lote_animal_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.solicitacao_parecer_alvo
    ADD CONSTRAINT solicitacao_parecer_alvo_lote_animal_id_fkey FOREIGN KEY (lote_animal_id) REFERENCES core.lote_animal(lote_animal_id);


--
-- Name: solicitacao_parecer_alvo solicitacao_parecer_alvo_ocorrencia_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.solicitacao_parecer_alvo
    ADD CONSTRAINT solicitacao_parecer_alvo_ocorrencia_id_fkey FOREIGN KEY (ocorrencia_id) REFERENCES core.ocorrencia_campo(ocorrencia_id);


--
-- Name: solicitacao_parecer_alvo solicitacao_parecer_alvo_solicitacao_parecer_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.solicitacao_parecer_alvo
    ADD CONSTRAINT solicitacao_parecer_alvo_solicitacao_parecer_id_fkey FOREIGN KEY (solicitacao_parecer_id) REFERENCES p14_veterinario.solicitacao_parecer(solicitacao_parecer_id);


--
-- Name: solicitacao_parecer solicitacao_parecer_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.solicitacao_parecer
    ADD CONSTRAINT solicitacao_parecer_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: solicitacao_parecer solicitacao_parecer_solicitante_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.solicitacao_parecer
    ADD CONSTRAINT solicitacao_parecer_solicitante_id_fkey FOREIGN KEY (solicitante_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: solicitacao_parecer solicitacao_parecer_unidade_id_fkey; Type: FK CONSTRAINT; Schema: p14_veterinario; Owner: -
--

ALTER TABLE ONLY p14_veterinario.solicitacao_parecer
    ADD CONSTRAINT solicitacao_parecer_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: complemento_solicitacao complemento_solicitacao_autor_pessoa_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.complemento_solicitacao
    ADD CONSTRAINT complemento_solicitacao_autor_pessoa_id_fkey FOREIGN KEY (autor_pessoa_id) REFERENCES core.pessoa(pessoa_id);


--
-- Name: complemento_solicitacao complemento_solicitacao_evidencia_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.complemento_solicitacao
    ADD CONSTRAINT complemento_solicitacao_evidencia_id_fkey FOREIGN KEY (evidencia_id) REFERENCES core.documento_evidencia(evidencia_id);


--
-- Name: complemento_solicitacao complemento_solicitacao_registrador_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.complemento_solicitacao
    ADD CONSTRAINT complemento_solicitacao_registrador_id_fkey FOREIGN KEY (registrador_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: complemento_solicitacao complemento_solicitacao_solicitacao_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.complemento_solicitacao
    ADD CONSTRAINT complemento_solicitacao_solicitacao_id_fkey FOREIGN KEY (solicitacao_id) REFERENCES p16_solicitacoes.solicitacao_atendimento(solicitacao_id);


--
-- Name: decisao_atendimento decisao_atendimento_gestor_decisor_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.decisao_atendimento
    ADD CONSTRAINT decisao_atendimento_gestor_decisor_id_fkey FOREIGN KEY (gestor_decisor_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: decisao_atendimento decisao_atendimento_solicitacao_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.decisao_atendimento
    ADD CONSTRAINT decisao_atendimento_solicitacao_id_fkey FOREIGN KEY (solicitacao_id) REFERENCES p16_solicitacoes.solicitacao_atendimento(solicitacao_id);


--
-- Name: decisao_atendimento decisao_atendimento_vinculo_verificado_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.decisao_atendimento
    ADD CONSTRAINT decisao_atendimento_vinculo_verificado_id_fkey FOREIGN KEY (vinculo_verificado_id) REFERENCES core.vinculo_acompanhamento(vinculo_id);


--
-- Name: encaminhamento_atendimento encaminhamento_atendimento_atividade_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.encaminhamento_atendimento
    ADD CONSTRAINT encaminhamento_atendimento_atividade_id_fkey FOREIGN KEY (atividade_id) REFERENCES core.atividade_manejo(atividade_id);


--
-- Name: encaminhamento_atendimento encaminhamento_atendimento_decisao_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.encaminhamento_atendimento
    ADD CONSTRAINT encaminhamento_atendimento_decisao_id_fkey FOREIGN KEY (decisao_id) REFERENCES p16_solicitacoes.decisao_atendimento(decisao_id);


--
-- Name: encaminhamento_atendimento encaminhamento_atendimento_ocorrencia_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.encaminhamento_atendimento
    ADD CONSTRAINT encaminhamento_atendimento_ocorrencia_id_fkey FOREIGN KEY (ocorrencia_id) REFERENCES core.ocorrencia_campo(ocorrencia_id);


--
-- Name: encaminhamento_atendimento encaminhamento_atendimento_responsavel_principal_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.encaminhamento_atendimento
    ADD CONSTRAINT encaminhamento_atendimento_responsavel_principal_id_fkey FOREIGN KEY (responsavel_principal_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: encaminhamento_atendimento encaminhamento_atendimento_solicitacao_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.encaminhamento_atendimento
    ADD CONSTRAINT encaminhamento_atendimento_solicitacao_id_fkey FOREIGN KEY (solicitacao_id) REFERENCES p16_solicitacoes.solicitacao_atendimento(solicitacao_id);


--
-- Name: encaminhamento_atendimento encaminhamento_atendimento_versao_orientacao_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.encaminhamento_atendimento
    ADD CONSTRAINT encaminhamento_atendimento_versao_orientacao_id_fkey FOREIGN KEY (versao_orientacao_id) REFERENCES core.versao_orientacao(versao_orientacao_id);


--
-- Name: encaminhamento_atendimento encaminhamento_atendimento_visita_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.encaminhamento_atendimento
    ADD CONSTRAINT encaminhamento_atendimento_visita_id_fkey FOREIGN KEY (visita_id) REFERENCES core.visita_tecnica(visita_id);


--
-- Name: providencia_protetiva_urgente providencia_protetiva_urgente_area_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.providencia_protetiva_urgente
    ADD CONSTRAINT providencia_protetiva_urgente_area_id_fkey FOREIGN KEY (area_id) REFERENCES core.area_manejo(area_id);


--
-- Name: providencia_protetiva_urgente providencia_protetiva_urgente_evidencia_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.providencia_protetiva_urgente
    ADD CONSTRAINT providencia_protetiva_urgente_evidencia_id_fkey FOREIGN KEY (evidencia_id) REFERENCES core.documento_evidencia(evidencia_id);


--
-- Name: providencia_protetiva_urgente providencia_protetiva_urgente_responsavel_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.providencia_protetiva_urgente
    ADD CONSTRAINT providencia_protetiva_urgente_responsavel_id_fkey FOREIGN KEY (responsavel_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: providencia_protetiva_urgente providencia_protetiva_urgente_solicitacao_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.providencia_protetiva_urgente
    ADD CONSTRAINT providencia_protetiva_urgente_solicitacao_id_fkey FOREIGN KEY (solicitacao_id) REFERENCES p16_solicitacoes.solicitacao_atendimento(solicitacao_id);


--
-- Name: solicitacao_atendimento solicitacao_atendimento_area_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.solicitacao_atendimento
    ADD CONSTRAINT solicitacao_atendimento_area_id_fkey FOREIGN KEY (area_id) REFERENCES core.area_manejo(area_id);


--
-- Name: solicitacao_atendimento solicitacao_atendimento_organizacao_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.solicitacao_atendimento
    ADD CONSTRAINT solicitacao_atendimento_organizacao_id_fkey FOREIGN KEY (organizacao_id) REFERENCES core.organizacao(organizacao_id);


--
-- Name: solicitacao_atendimento solicitacao_atendimento_solicitacao_referencia_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.solicitacao_atendimento
    ADD CONSTRAINT solicitacao_atendimento_solicitacao_referencia_id_fkey FOREIGN KEY (solicitacao_referencia_id) REFERENCES p16_solicitacoes.solicitacao_atendimento(solicitacao_id);


--
-- Name: solicitacao_atendimento solicitacao_atendimento_solicitante_pessoa_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.solicitacao_atendimento
    ADD CONSTRAINT solicitacao_atendimento_solicitante_pessoa_id_fkey FOREIGN KEY (solicitante_pessoa_id) REFERENCES core.pessoa(pessoa_id);


--
-- Name: solicitacao_atendimento solicitacao_atendimento_unidade_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.solicitacao_atendimento
    ADD CONSTRAINT solicitacao_atendimento_unidade_id_fkey FOREIGN KEY (unidade_id) REFERENCES core.unidade_produtiva(unidade_id);


--
-- Name: triagem_atendimento triagem_atendimento_indicacao_duplicidade_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.triagem_atendimento
    ADD CONSTRAINT triagem_atendimento_indicacao_duplicidade_id_fkey FOREIGN KEY (indicacao_duplicidade_id) REFERENCES p16_solicitacoes.solicitacao_atendimento(solicitacao_id);


--
-- Name: triagem_atendimento triagem_atendimento_parecer_rt_participacao_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.triagem_atendimento
    ADD CONSTRAINT triagem_atendimento_parecer_rt_participacao_id_fkey FOREIGN KEY (parecer_rt_participacao_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: triagem_atendimento triagem_atendimento_solicitacao_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.triagem_atendimento
    ADD CONSTRAINT triagem_atendimento_solicitacao_id_fkey FOREIGN KEY (solicitacao_id) REFERENCES p16_solicitacoes.solicitacao_atendimento(solicitacao_id);


--
-- Name: triagem_atendimento triagem_atendimento_tecnico_responsavel_id_fkey; Type: FK CONSTRAINT; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE ONLY p16_solicitacoes.triagem_atendimento
    ADD CONSTRAINT triagem_atendimento_tecnico_responsavel_id_fkey FOREIGN KEY (tecnico_responsavel_id) REFERENCES core.participacao_organizacional(participacao_id);


--
-- Name: area_manejo; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.area_manejo ENABLE ROW LEVEL SECURITY;

--
-- Name: atividade_manejo; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.atividade_manejo ENABLE ROW LEVEL SECURITY;

--
-- Name: documento_evidencia; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.documento_evidencia ENABLE ROW LEVEL SECURITY;

--
-- Name: lote_animal; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.lote_animal ENABLE ROW LEVEL SECURITY;

--
-- Name: ocorrencia_campo; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.ocorrencia_campo ENABLE ROW LEVEL SECURITY;

--
-- Name: participacao_organizacional; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.participacao_organizacional ENABLE ROW LEVEL SECURITY;

--
-- Name: participacao_unidade; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.participacao_unidade ENABLE ROW LEVEL SECURITY;

--
-- Name: area_manejo pol_area_unidade; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_area_unidade ON core.area_manejo FOR SELECT TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor USING (core.fn_acesso_unidade_qualquer_org(unidade_id));


--
-- Name: atividade_manejo pol_atividade_unidade; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_atividade_unidade ON core.atividade_manejo TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id)) WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));


--
-- Name: documento_evidencia pol_evidencia_unidade; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_evidencia_unidade ON core.documento_evidencia TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id)) WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));


--
-- Name: lote_animal pol_lote_unidade; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_lote_unidade ON core.lote_animal FOR SELECT TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));


--
-- Name: ocorrencia_campo pol_ocorrencia_unidade; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_ocorrencia_unidade ON core.ocorrencia_campo TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id)) WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));


--
-- Name: participacao_organizacional pol_part_org_isolamento; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_part_org_isolamento ON core.participacao_organizacional TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_admin_org USING (((organizacao_id = core.fn_organizacao_atual_id()) AND core.fn_participacao_ativa_na_org(organizacao_id))) WITH CHECK (((organizacao_id = core.fn_organizacao_atual_id()) AND core.fn_participacao_ativa_na_org(organizacao_id)));


--
-- Name: participacao_unidade pol_part_uni_isolamento; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_part_uni_isolamento ON core.participacao_unidade TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_admin_org USING ((EXISTS ( SELECT 1
   FROM core.participacao_organizacional po
  WHERE ((po.participacao_id = participacao_unidade.participacao_id) AND (po.organizacao_id = core.fn_organizacao_atual_id()) AND core.fn_participacao_ativa_na_org(po.organizacao_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM core.participacao_organizacional po
  WHERE ((po.participacao_id = participacao_unidade.participacao_id) AND (po.organizacao_id = core.fn_organizacao_atual_id()) AND core.fn_participacao_ativa_na_org(po.organizacao_id)))));


--
-- Name: unidade_produtiva pol_unidade_acesso; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_unidade_acesso ON core.unidade_produtiva FOR SELECT TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor USING (core.fn_acesso_unidade_qualquer_org(unidade_id));


--
-- Name: unidade_produtiva pol_unidade_admin_org; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_unidade_admin_org ON core.unidade_produtiva FOR SELECT TO silvipro_admin_org USING ((EXISTS ( SELECT 1
   FROM core.vinculo_acompanhamento v
  WHERE ((v.unidade_id = unidade_produtiva.unidade_id) AND (v.organizacao_id = core.fn_organizacao_atual_id()) AND core.fn_participacao_ativa_na_org(v.organizacao_id)))));


--
-- Name: versao_orientacao pol_versao_ori_unidade; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_versao_ori_unidade ON core.versao_orientacao TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id)) WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));


--
-- Name: vinculo_acompanhamento pol_vinculo_admin; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_vinculo_admin ON core.vinculo_acompanhamento FOR SELECT TO silvipro_admin_org USING (((organizacao_id = core.fn_organizacao_atual_id()) AND core.fn_participacao_ativa_na_org(organizacao_id)));


--
-- Name: vinculo_acompanhamento pol_vinculo_unidade; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_vinculo_unidade ON core.vinculo_acompanhamento TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id)) WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));


--
-- Name: visita_tecnica pol_visita_unidade; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY pol_visita_unidade ON core.visita_tecnica TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_produtor USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id)) WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));


--
-- Name: unidade_produtiva; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.unidade_produtiva ENABLE ROW LEVEL SECURITY;

--
-- Name: versao_orientacao; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.versao_orientacao ENABLE ROW LEVEL SECURITY;

--
-- Name: vinculo_acompanhamento; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.vinculo_acompanhamento ENABLE ROW LEVEL SECURITY;

--
-- Name: visita_tecnica; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.visita_tecnica ENABLE ROW LEVEL SECURITY;

--
-- Name: avaliacao_agronomica_posterior; Type: ROW SECURITY; Schema: p06_operacao; Owner: -
--

ALTER TABLE p06_operacao.avaliacao_agronomica_posterior ENABLE ROW LEVEL SECURITY;

--
-- Name: conferencia_execucao; Type: ROW SECURITY; Schema: p06_operacao; Owner: -
--

ALTER TABLE p06_operacao.conferencia_execucao ENABLE ROW LEVEL SECURITY;

--
-- Name: liberacao_atividade; Type: ROW SECURITY; Schema: p06_operacao; Owner: -
--

ALTER TABLE p06_operacao.liberacao_atividade ENABLE ROW LEVEL SECURITY;

--
-- Name: avaliacao_agronomica_posterior pol_p06_avaliacao; Type: POLICY; Schema: p06_operacao; Owner: -
--

CREATE POLICY pol_p06_avaliacao ON p06_operacao.avaliacao_agronomica_posterior TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_produtor USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id)) WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));


--
-- Name: conferencia_execucao pol_p06_conferencia; Type: POLICY; Schema: p06_operacao; Owner: -
--

CREATE POLICY pol_p06_conferencia ON p06_operacao.conferencia_execucao TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor USING ((EXISTS ( SELECT 1
   FROM core.atividade_manejo a
  WHERE ((a.atividade_id = conferencia_execucao.atividade_id) AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM core.atividade_manejo a
  WHERE ((a.atividade_id = conferencia_execucao.atividade_id) AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)))));


--
-- Name: registro_execucao pol_p06_execucao; Type: POLICY; Schema: p06_operacao; Owner: -
--

CREATE POLICY pol_p06_execucao ON p06_operacao.registro_execucao TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador USING ((EXISTS ( SELECT 1
   FROM core.atividade_manejo a
  WHERE ((a.atividade_id = registro_execucao.atividade_id) AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM core.atividade_manejo a
  WHERE ((a.atividade_id = registro_execucao.atividade_id) AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)))));


--
-- Name: liberacao_atividade pol_p06_liberacao; Type: POLICY; Schema: p06_operacao; Owner: -
--

CREATE POLICY pol_p06_liberacao ON p06_operacao.liberacao_atividade TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador USING ((EXISTS ( SELECT 1
   FROM core.atividade_manejo a
  WHERE ((a.atividade_id = liberacao_atividade.atividade_id) AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM core.atividade_manejo a
  WHERE ((a.atividade_id = liberacao_atividade.atividade_id) AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)))));


--
-- Name: suspensao_atividade pol_p06_suspensao; Type: POLICY; Schema: p06_operacao; Owner: -
--

CREATE POLICY pol_p06_suspensao ON p06_operacao.suspensao_atividade TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador USING ((EXISTS ( SELECT 1
   FROM core.atividade_manejo a
  WHERE ((a.atividade_id = suspensao_atividade.atividade_id) AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM core.atividade_manejo a
  WHERE ((a.atividade_id = suspensao_atividade.atividade_id) AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)))));


--
-- Name: registro_execucao; Type: ROW SECURITY; Schema: p06_operacao; Owner: -
--

ALTER TABLE p06_operacao.registro_execucao ENABLE ROW LEVEL SECURITY;

--
-- Name: suspensao_atividade; Type: ROW SECURITY; Schema: p06_operacao; Owner: -
--

ALTER TABLE p06_operacao.suspensao_atividade ENABLE ROW LEVEL SECURITY;

--
-- Name: conferencia_recebimento; Type: ROW SECURITY; Schema: p12_mudas; Owner: -
--

ALTER TABLE p12_mudas.conferencia_recebimento ENABLE ROW LEVEL SECURITY;

--
-- Name: entrega_mudas; Type: ROW SECURITY; Schema: p12_mudas; Owner: -
--

ALTER TABLE p12_mudas.entrega_mudas ENABLE ROW LEVEL SECURITY;

--
-- Name: fornecedor; Type: ROW SECURITY; Schema: p12_mudas; Owner: -
--

ALTER TABLE p12_mudas.fornecedor ENABLE ROW LEVEL SECURITY;

--
-- Name: item_entrega; Type: ROW SECURITY; Schema: p12_mudas; Owner: -
--

ALTER TABLE p12_mudas.item_entrega ENABLE ROW LEVEL SECURITY;

--
-- Name: conferencia_recebimento pol_p12_conferencia; Type: POLICY; Schema: p12_mudas; Owner: -
--

CREATE POLICY pol_p12_conferencia ON p12_mudas.conferencia_recebimento TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador USING ((EXISTS ( SELECT 1
   FROM p12_mudas.entrega_mudas e
  WHERE ((e.entrega_id = conferencia_recebimento.entrega_id) AND core.fn_acesso_unidade_autorizado(e.organizacao_id, e.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM p12_mudas.entrega_mudas e
  WHERE ((e.entrega_id = conferencia_recebimento.entrega_id) AND core.fn_acesso_unidade_autorizado(e.organizacao_id, e.unidade_id)))));


--
-- Name: entrega_mudas pol_p12_entrega; Type: POLICY; Schema: p12_mudas; Owner: -
--

CREATE POLICY pol_p12_entrega ON p12_mudas.entrega_mudas TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id)) WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));


--
-- Name: fornecedor pol_p12_fornecedor; Type: POLICY; Schema: p12_mudas; Owner: -
--

CREATE POLICY pol_p12_fornecedor ON p12_mudas.fornecedor TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador USING (((organizacao_id = core.fn_organizacao_atual_id()) AND core.fn_participacao_ativa_na_org(organizacao_id))) WITH CHECK (((organizacao_id = core.fn_organizacao_atual_id()) AND core.fn_participacao_ativa_na_org(organizacao_id)));


--
-- Name: item_entrega pol_p12_item; Type: POLICY; Schema: p12_mudas; Owner: -
--

CREATE POLICY pol_p12_item ON p12_mudas.item_entrega TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador, silvipro_produtor USING ((EXISTS ( SELECT 1
   FROM p12_mudas.entrega_mudas e
  WHERE ((e.entrega_id = item_entrega.entrega_id) AND core.fn_acesso_unidade_autorizado(e.organizacao_id, e.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM p12_mudas.entrega_mudas e
  WHERE ((e.entrega_id = item_entrega.entrega_id) AND core.fn_acesso_unidade_autorizado(e.organizacao_id, e.unidade_id)))));


--
-- Name: uso_muda_atividade pol_p12_uso; Type: POLICY; Schema: p12_mudas; Owner: -
--

CREATE POLICY pol_p12_uso ON p12_mudas.uso_muda_atividade TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_operador USING ((EXISTS ( SELECT 1
   FROM core.atividade_manejo a
  WHERE ((a.atividade_id = uso_muda_atividade.atividade_id) AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM core.atividade_manejo a
  WHERE ((a.atividade_id = uso_muda_atividade.atividade_id) AND core.fn_acesso_unidade_autorizado(a.organizacao_id, a.unidade_id)))));


--
-- Name: uso_muda_atividade; Type: ROW SECURITY; Schema: p12_mudas; Owner: -
--

ALTER TABLE p12_mudas.uso_muda_atividade ENABLE ROW LEVEL SECURITY;

--
-- Name: incorporacao_parecer; Type: ROW SECURITY; Schema: p14_veterinario; Owner: -
--

ALTER TABLE p14_veterinario.incorporacao_parecer ENABLE ROW LEVEL SECURITY;

--
-- Name: manifestacao_parecer; Type: ROW SECURITY; Schema: p14_veterinario; Owner: -
--

ALTER TABLE p14_veterinario.manifestacao_parecer ENABLE ROW LEVEL SECURITY;

--
-- Name: parecer_veterinario; Type: ROW SECURITY; Schema: p14_veterinario; Owner: -
--

ALTER TABLE p14_veterinario.parecer_veterinario ENABLE ROW LEVEL SECURITY;

--
-- Name: incorporacao_parecer pol_p14_incorporacao; Type: POLICY; Schema: p14_veterinario; Owner: -
--

CREATE POLICY pol_p14_incorporacao ON p14_veterinario.incorporacao_parecer TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica USING ((EXISTS ( SELECT 1
   FROM (p14_veterinario.manifestacao_parecer mp
     JOIN p14_veterinario.parecer_veterinario pv ON ((pv.parecer_id = mp.parecer_id)))
  WHERE ((mp.manifestacao_id = incorporacao_parecer.manifestacao_id) AND core.fn_acesso_unidade_autorizado(pv.organizacao_id, pv.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM (p14_veterinario.manifestacao_parecer mp
     JOIN p14_veterinario.parecer_veterinario pv ON ((pv.parecer_id = mp.parecer_id)))
  WHERE ((mp.manifestacao_id = incorporacao_parecer.manifestacao_id) AND core.fn_acesso_unidade_autorizado(pv.organizacao_id, pv.unidade_id)))));


--
-- Name: manifestacao_parecer pol_p14_manifestacao; Type: POLICY; Schema: p14_veterinario; Owner: -
--

CREATE POLICY pol_p14_manifestacao ON p14_veterinario.manifestacao_parecer TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica USING ((EXISTS ( SELECT 1
   FROM p14_veterinario.parecer_veterinario pv
  WHERE ((pv.parecer_id = manifestacao_parecer.parecer_id) AND core.fn_acesso_unidade_autorizado(pv.organizacao_id, pv.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM p14_veterinario.parecer_veterinario pv
  WHERE ((pv.parecer_id = manifestacao_parecer.parecer_id) AND core.fn_acesso_unidade_autorizado(pv.organizacao_id, pv.unidade_id)))));


--
-- Name: parecer_veterinario pol_p14_parecer; Type: POLICY; Schema: p14_veterinario; Owner: -
--

CREATE POLICY pol_p14_parecer ON p14_veterinario.parecer_veterinario TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id)) WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));


--
-- Name: restricao_veterinaria pol_p14_restricao; Type: POLICY; Schema: p14_veterinario; Owner: -
--

CREATE POLICY pol_p14_restricao ON p14_veterinario.restricao_veterinaria TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica USING ((EXISTS ( SELECT 1
   FROM core.lote_animal la
  WHERE ((la.lote_animal_id = restricao_veterinaria.lote_animal_id) AND core.fn_acesso_unidade_autorizado(la.organizacao_id, la.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM core.lote_animal la
  WHERE ((la.lote_animal_id = restricao_veterinaria.lote_animal_id) AND core.fn_acesso_unidade_autorizado(la.organizacao_id, la.unidade_id)))));


--
-- Name: solicitacao_parecer pol_p14_solicitacao; Type: POLICY; Schema: p14_veterinario; Owner: -
--

CREATE POLICY pol_p14_solicitacao ON p14_veterinario.solicitacao_parecer TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id)) WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));


--
-- Name: restricao_veterinaria; Type: ROW SECURITY; Schema: p14_veterinario; Owner: -
--

ALTER TABLE p14_veterinario.restricao_veterinaria ENABLE ROW LEVEL SECURITY;

--
-- Name: solicitacao_parecer; Type: ROW SECURITY; Schema: p14_veterinario; Owner: -
--

ALTER TABLE p14_veterinario.solicitacao_parecer ENABLE ROW LEVEL SECURITY;

--
-- Name: complemento_solicitacao; Type: ROW SECURITY; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE p16_solicitacoes.complemento_solicitacao ENABLE ROW LEVEL SECURITY;

--
-- Name: decisao_atendimento; Type: ROW SECURITY; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE p16_solicitacoes.decisao_atendimento ENABLE ROW LEVEL SECURITY;

--
-- Name: encaminhamento_atendimento; Type: ROW SECURITY; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE p16_solicitacoes.encaminhamento_atendimento ENABLE ROW LEVEL SECURITY;

--
-- Name: complemento_solicitacao pol_p16_complemento; Type: POLICY; Schema: p16_solicitacoes; Owner: -
--

CREATE POLICY pol_p16_complemento ON p16_solicitacoes.complemento_solicitacao TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_produtor USING ((EXISTS ( SELECT 1
   FROM p16_solicitacoes.solicitacao_atendimento s
  WHERE ((s.solicitacao_id = complemento_solicitacao.solicitacao_id) AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM p16_solicitacoes.solicitacao_atendimento s
  WHERE ((s.solicitacao_id = complemento_solicitacao.solicitacao_id) AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)))));


--
-- Name: decisao_atendimento pol_p16_decisao; Type: POLICY; Schema: p16_solicitacoes; Owner: -
--

CREATE POLICY pol_p16_decisao ON p16_solicitacoes.decisao_atendimento TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_produtor USING ((EXISTS ( SELECT 1
   FROM p16_solicitacoes.solicitacao_atendimento s
  WHERE ((s.solicitacao_id = decisao_atendimento.solicitacao_id) AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM p16_solicitacoes.solicitacao_atendimento s
  WHERE ((s.solicitacao_id = decisao_atendimento.solicitacao_id) AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)))));


--
-- Name: encaminhamento_atendimento pol_p16_encaminhamento; Type: POLICY; Schema: p16_solicitacoes; Owner: -
--

CREATE POLICY pol_p16_encaminhamento ON p16_solicitacoes.encaminhamento_atendimento TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_produtor USING ((EXISTS ( SELECT 1
   FROM p16_solicitacoes.solicitacao_atendimento s
  WHERE ((s.solicitacao_id = encaminhamento_atendimento.solicitacao_id) AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM p16_solicitacoes.solicitacao_atendimento s
  WHERE ((s.solicitacao_id = encaminhamento_atendimento.solicitacao_id) AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)))));


--
-- Name: providencia_protetiva_urgente pol_p16_providencia; Type: POLICY; Schema: p16_solicitacoes; Owner: -
--

CREATE POLICY pol_p16_providencia ON p16_solicitacoes.providencia_protetiva_urgente TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica USING ((EXISTS ( SELECT 1
   FROM p16_solicitacoes.solicitacao_atendimento s
  WHERE ((s.solicitacao_id = providencia_protetiva_urgente.solicitacao_id) AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM p16_solicitacoes.solicitacao_atendimento s
  WHERE ((s.solicitacao_id = providencia_protetiva_urgente.solicitacao_id) AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)))));


--
-- Name: solicitacao_atendimento pol_p16_solicitacao; Type: POLICY; Schema: p16_solicitacoes; Owner: -
--

CREATE POLICY pol_p16_solicitacao ON p16_solicitacoes.solicitacao_atendimento TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica, silvipro_produtor USING (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id)) WITH CHECK (core.fn_acesso_unidade_autorizado(organizacao_id, unidade_id));


--
-- Name: triagem_atendimento pol_p16_triagem; Type: POLICY; Schema: p16_solicitacoes; Owner: -
--

CREATE POLICY pol_p16_triagem ON p16_solicitacoes.triagem_atendimento TO silvipro_gestor, silvipro_tecnico, silvipro_resp_tecnica USING ((EXISTS ( SELECT 1
   FROM p16_solicitacoes.solicitacao_atendimento s
  WHERE ((s.solicitacao_id = triagem_atendimento.solicitacao_id) AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM p16_solicitacoes.solicitacao_atendimento s
  WHERE ((s.solicitacao_id = triagem_atendimento.solicitacao_id) AND core.fn_acesso_unidade_autorizado(s.organizacao_id, s.unidade_id)))));


--
-- Name: providencia_protetiva_urgente; Type: ROW SECURITY; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE p16_solicitacoes.providencia_protetiva_urgente ENABLE ROW LEVEL SECURITY;

--
-- Name: solicitacao_atendimento; Type: ROW SECURITY; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE p16_solicitacoes.solicitacao_atendimento ENABLE ROW LEVEL SECURITY;

--
-- Name: triagem_atendimento; Type: ROW SECURITY; Schema: p16_solicitacoes; Owner: -
--

ALTER TABLE p16_solicitacoes.triagem_atendimento ENABLE ROW LEVEL SECURITY;

--
-- PostgreSQL database dump complete
--

\unrestrict zx0ibvrbR5oUYjPFVAhGw06ZS429gKFaF3yC9aMEYgFTedZUNyX9l4lnNwA8cP8

