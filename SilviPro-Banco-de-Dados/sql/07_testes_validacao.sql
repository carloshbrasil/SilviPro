-- ============================================================================
-- PROJETO ACADEMICO DE BANCO DE DADOS - SILVIPRO (P06, P12, P14 e P16)
-- Arquivo: sql/07_testes_validacao.sql
-- Objetivo: Suite automatizada de testes positivos (TP-01..TP-09) e negativos
--           (TN-01..TN-15) validando integridade, regras de negocio, GRANT/REVOKE
--           e Row Level Security (RLS) com papeis restritos (SET LOCAL ROLE).
-- Compatibilidade: Supabase SQL Editor e PostgreSQL local.
-- Nota: Todos os testes executam em subtransacoes revertidas (ou sem alterar
--       o estado final da base) para garantir reprodutibilidade total.
-- ============================================================================

-- Tabela temporaria de sessao para consolidar a matriz de resultados reais
CREATE TEMP TABLE IF NOT EXISTS _resultado_testes (
    id_teste      VARCHAR(10),
    categoria     VARCHAR(15),
    modelo        VARCHAR(15),
    papel         VARCHAR(30),
    regra         VARCHAR(60),
    esperado      TEXT,
    obtido        TEXT,
    situacao      VARCHAR(15)
);
TRUNCATE _resultado_testes;

-- ============================================================================
-- PARTE A: TESTES POSITIVOS (TP-01 a TP-09)
-- ============================================================================

-- TP-01: Operador autorizado (Joao) consulta apenas atividades da UP-01 (RLS)
DO $$
DECLARE v_qtd INT; v_outras INT;
BEGIN
    SET LOCAL ROLE silvipro_operador;
    SET LOCAL app.current_pessoa_id = '3';
    SET LOCAL app.current_organizacao_id = '1';

    SELECT COUNT(*) INTO v_qtd FROM core.atividade_manejo;
    SELECT COUNT(*) INTO v_outras FROM core.atividade_manejo WHERE unidade_id <> 1;

    RESET ROLE;
    INSERT INTO _resultado_testes VALUES (
        'TP-01', 'Positivo', 'P06', 'silvipro_operador', 'E03-P09 / RLS unidade',
        'Joao consulta apenas atividades da UP-01 (5 linhas, 0 de outras unidades)',
        format('Retornou %s atividades da UP-01 e %s de outras unidades', v_qtd, v_outras),
        CASE WHEN v_qtd = 5 AND v_outras = 0 THEN 'APROVADO' ELSE 'REPROVADO' END
    );
END;
$$;

-- TP-02: Operador autorizado (Joao) registra execucao valida em atividade liberada (ATIV-05)
DO $$
DECLARE v_id BIGINT;
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_operador;
        SET LOCAL app.current_pessoa_id = '3';
        SET LOCAL app.current_organizacao_id = '1';

        UPDATE core.atividade_manejo SET status = 'em_execucao' WHERE atividade_id = 5;
        INSERT INTO p06_operacao.registro_execucao
            (atividade_id, liberacao_id, versao_orientacao_usada_id, tipo_execucao,
             inicio_real, descricao_realizado, quantidade_realizada, unidade_medida,
             executor_principal_id, registrador_id)
        VALUES (5, 5, 1, 'servico_novo', NOW(), 'Plantio teste positivo TP-02', 50, 'mudas', 3, 3)
        RETURNING registro_execucao_id INTO v_id;

        RAISE EXCEPTION 'ROLLBACK_OK:%', v_id;
    EXCEPTION WHEN OTHERS THEN
        RESET ROLE;
        IF SQLERRM LIKE 'ROLLBACK_OK:%' THEN
            INSERT INTO _resultado_testes VALUES (
                'TP-02', 'Positivo', 'P06', 'silvipro_operador', 'RN-P06-01 (execucao autorizada)',
                'INSERT em registro_execucao permitido para atividade liberada',
                'Insercao concluida com sucesso (' || SQLERRM || ') e revertida para preservar base',
                'APROVADO'
            );
        ELSE
            INSERT INTO _resultado_testes VALUES ('TP-02', 'Positivo', 'P06', 'silvipro_operador', 'RN-P06-01', 'Sucesso', SQLERRM, 'REPROVADO');
        END IF;
    END;
END;
$$;

-- TP-03: Tecnico (Marcelo) conclui ATIV-02 (orientacao retirada) COM parecer previo da RT Camila (DN-P06-08)
DO $$
DECLARE v_id BIGINT;
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_tecnico;
        SET LOCAL app.current_pessoa_id = '2';
        SET LOCAL app.current_organizacao_id = '1';

        INSERT INTO p06_operacao.conferencia_execucao
            (atividade_id, registro_execucao_id, conferente_id, criterio_aplicado, resultado,
             fundamento_decisao, parecer_rt_participacao_id, parecer_rt_texto)
        VALUES (2, 3, 2, 'Criterio de poda limpa', 'concluida',
                'Concluida apos parecer favoravel da RT sobre poda ja realizada antes da retirada.',
                4, 'Camila Nunes: poda ja executada nao compromete sanidade; aceite liberado.')
        RETURNING conferencia_id INTO v_id;

        RAISE EXCEPTION 'ROLLBACK_OK:%', v_id;
    EXCEPTION WHEN OTHERS THEN
        RESET ROLE;
        IF SQLERRM LIKE 'ROLLBACK_OK:%' THEN
            INSERT INTO _resultado_testes VALUES (
                'TP-03', 'Positivo', 'P06', 'silvipro_tecnico', 'DN-P06-08 (conferencia com parecer RT)',
                'Conclusao permitida com parecer da RT Camila apos retirada da orientacao',
                'Conferencia registrada com sucesso (' || SQLERRM || ')',
                'APROVADO'
            );
        ELSE
            INSERT INTO _resultado_testes VALUES ('TP-03', 'Positivo', 'P06', 'silvipro_tecnico', 'DN-P06-08', 'Sucesso', SQLERRM, 'REPROVADO');
        END IF;
    END;
END;
$$;

-- TP-04: Operador (Joao) aplica quantidade de mudas conferidas dentro do saldo disponivel (DN-P12-04)
DO $$
DECLARE v_id BIGINT;
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_operador;
        SET LOCAL app.current_pessoa_id = '3';
        SET LOCAL app.current_organizacao_id = '1';

        INSERT INTO p12_mudas.uso_muda_atividade
            (item_entrega_id, atividade_id, area_id, quantidade_utilizada, unidade_medida, data_aplicacao, registrador_id)
        VALUES (1, 5, 1, 100, 'mudas', CURRENT_DATE, 3)
        RETURNING uso_muda_id INTO v_id;

        RAISE EXCEPTION 'ROLLBACK_OK:%', v_id;
    EXCEPTION WHEN OTHERS THEN
        RESET ROLE;
        IF SQLERRM LIKE 'ROLLBACK_OK:%' THEN
            INSERT INTO _resultado_testes VALUES (
                'TP-04', 'Positivo', 'P12', 'silvipro_operador', 'DN-P12-04 (uso dentro do saldo)',
                'Uso de 100 mudas permitido (300 + 100 = 400 <= 480 conferidas)',
                'Uso registrado com sucesso (' || SQLERRM || ')',
                'APROVADO'
            );
        ELSE
            INSERT INTO _resultado_testes VALUES ('TP-04', 'Positivo', 'P12', 'silvipro_operador', 'DN-P12-04', 'Sucesso', SQLERRM, 'REPROVADO');
        END IF;
    END;
END;
$$;

-- TP-05: Responsavel Tecnica (Camila) decide substituicao tecnica de mudas em P12 (RN-P12-04)
DO $$
DECLARE v_rows INT;
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_resp_tecnica;
        SET LOCAL app.current_pessoa_id = '4';
        SET LOCAL app.current_organizacao_id = '1';

        UPDATE p12_mudas.conferencia_recebimento
        SET decisao_rt_substituicao = 'recusada',
            rt_participacao_id      = 4,
            parecer_rt              = 'Corymbia citriodora nao atende espacamento e sombreamento prescritos para o Talhao 1.'
        WHERE conferencia_recebimento_id = 4;
        GET DIAGNOSTICS v_rows = ROW_COUNT;

        RAISE EXCEPTION 'ROLLBACK_OK:%', v_rows;
    EXCEPTION WHEN OTHERS THEN
        RESET ROLE;
        IF SQLERRM LIKE 'ROLLBACK_OK:1' THEN
            INSERT INTO _resultado_testes VALUES (
                'TP-05', 'Positivo', 'P12', 'silvipro_resp_tecnica', 'RN-P12-04 (decisao RT substituicao)',
                'Camila atualiza decisao_rt_substituicao e parecer_rt (1 linha)',
                'Atualizacao permitida e validada (1 linha afetada)',
                'APROVADO'
            );
        ELSE
            INSERT INTO _resultado_testes VALUES ('TP-05', 'Positivo', 'P12', 'silvipro_resp_tecnica', 'RN-P12-04', '1 linha', SQLERRM, 'REPROVADO');
        END IF;
    END;
END;
$$;

-- TP-06: Tecnico (Marcelo) registra retificacao de parecer veterinario preservando emissao anterior (RN-P14-03)
DO $$
DECLARE v_id BIGINT;
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_tecnico;
        SET LOCAL app.current_pessoa_id = '2';
        SET LOCAL app.current_organizacao_id = '1';

        UPDATE p14_veterinario.manifestacao_parecer SET vigente = FALSE WHERE manifestacao_id = 2;
        INSERT INTO p14_veterinario.manifestacao_parecer
            (parecer_id, numero_emissao, manifestacao_anterior_id, data_emissao_profissional,
             registrador_id, conclusao, limites_parecer, trecho_fundamento, motivo_retificacao, vigente)
        VALUES (1, 3, 2, CURRENT_DATE, 2,
                'Reavaliacao favoravel: liberacao gradual permitida apos 48h de observacao.',
                'Restrito ao Lote B01.', 'Exame locomotor sem claudicacao.', 'Nova avaliacao clinica externa.', TRUE)
        RETURNING manifestacao_id INTO v_id;

        RAISE EXCEPTION 'ROLLBACK_OK:%', v_id;
    EXCEPTION WHEN OTHERS THEN
        RESET ROLE;
        IF SQLERRM LIKE 'ROLLBACK_OK:%' THEN
            INSERT INTO _resultado_testes VALUES (
                'TP-06', 'Positivo', 'P14', 'silvipro_tecnico', 'RN-P14-03 (retificacao encadeada)',
                'Nova emissao 3 inserida com manifestacao_anterior_id=2 preservando historico',
                'Emissao 3 registrada preservando emissoes 1 e 2 (' || SQLERRM || ')',
                'APROVADO'
            );
        ELSE
            INSERT INTO _resultado_testes VALUES ('TP-06', 'Positivo', 'P14', 'silvipro_tecnico', 'RN-P14-03', 'Sucesso', SQLERRM, 'REPROVADO');
        END IF;
    END;
END;
$$;

-- TP-07: Produtor (Rafael) abre nova solicitacao na propria unidade UP-01 e consulta apenas UP-01 (P16 + RLS)
DO $$
DECLARE v_id BIGINT; v_visiveis INT; v_alheias INT;
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_produtor;
        SET LOCAL app.current_pessoa_id = '5';
        SET LOCAL app.current_organizacao_id = '1';

        INSERT INTO p16_solicitacoes.solicitacao_atendimento
            (organizacao_id, unidade_id, area_id, codigo, solicitante_pessoa_id,
             contato_solicitante, motivo, urgencia_percebida)
        VALUES (1, 1, 2, 'SOL-2026-TP07', 5, '(31) 99200-0005',
                'Solicitacao de visita para verificar bebedouro no Piquete 02.', 'media')
        RETURNING solicitacao_id INTO v_id;

        SELECT COUNT(*) INTO v_visiveis FROM p16_solicitacoes.solicitacao_atendimento;
        SELECT COUNT(*) INTO v_alheias  FROM p16_solicitacoes.solicitacao_atendimento WHERE unidade_id <> 1;

        RAISE EXCEPTION 'ROLLBACK_OK:%:%:%', v_id, v_visiveis, v_alheias;
    EXCEPTION WHEN OTHERS THEN
        RESET ROLE;
        IF SQLERRM LIKE 'ROLLBACK_OK:%:5:0' THEN
            INSERT INTO _resultado_testes VALUES (
                'TP-07', 'Positivo', 'P16', 'silvipro_produtor', 'E05-P05 / RLS unidade produtor',
                'Rafael insere solicitacao na UP-01 e enxerga apenas UP-01 (5 linhas, 0 de UP-02)',
                'Insercao aprovada e RLS isolou UP-02 (' || SQLERRM || ')',
                'APROVADO'
            );
        ELSE
            INSERT INTO _resultado_testes VALUES ('TP-07', 'Positivo', 'P16', 'silvipro_produtor', 'E05-P05', '5 linhas UP-01, 0 alheias', SQLERRM, 'REPROVADO');
        END IF;
    END;
END;
$$;

-- TP-08: Gestora (Helena) decide solicitacao SOL-03 e registra encaminhamento valido (P16)
DO $$
DECLARE v_dec_id BIGINT; v_enc_id BIGINT;
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_gestor;
        SET LOCAL app.current_pessoa_id = '1';
        SET LOCAL app.current_organizacao_id = '1';

        INSERT INTO p16_solicitacoes.decisao_atendimento
            (solicitacao_id, gestor_decisor_id, tipo_decisao, prioridade_atribuida, vinculo_verificado_id, justificativa)
        VALUES (3, 1, 'aceita_encaminhamento', 'alta', 1, 'Cerca rompida confirmada; encaminhar manutencao urgente.')
        RETURNING decisao_id INTO v_dec_id;

        INSERT INTO p16_solicitacoes.encaminhamento_atendimento
            (decisao_id, solicitacao_id, tipo_destino, descricao, responsavel_principal_id)
        VALUES (v_dec_id, 3, 'atividade_manejo', 'Planejar reparo definitivo de 15m de cerca no Talhao 1.', 2)
        RETURNING encaminhamento_id INTO v_enc_id;

        RAISE EXCEPTION 'ROLLBACK_OK:%:%', v_dec_id, v_enc_id;
    EXCEPTION WHEN OTHERS THEN
        RESET ROLE;
        IF SQLERRM LIKE 'ROLLBACK_OK:%' THEN
            INSERT INTO _resultado_testes VALUES (
                'TP-08', 'Positivo', 'P16', 'silvipro_gestor', 'R119 / RN-P16-03 (decisao e encaminhamento)',
                'Helena registra decisao institucional e encaminhamento',
                'Decisao e encaminhamento registrados (' || SQLERRM || ')',
                'APROVADO'
            );
        ELSE
            INSERT INTO _resultado_testes VALUES ('TP-08', 'Positivo', 'P16', 'silvipro_gestor', 'R119 / RN-P16-03', 'Sucesso', SQLERRM, 'REPROVADO');
        END IF;
    END;
END;
$$;

-- TP-09: Admin Organizacional (Lucas) atualiza status de participacao na propria organizacao IAPS (E02-P10)
DO $$
DECLARE v_rows INT;
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_admin_org;
        SET LOCAL app.current_pessoa_id = '8';
        SET LOCAL app.current_organizacao_id = '1';

        UPDATE core.participacao_organizacional
        SET motivo_alteracao = 'Conferencia periodica de cadastro organizacional IAPS.'
        WHERE participacao_id = 3;
        GET DIAGNOSTICS v_rows = ROW_COUNT;

        RAISE EXCEPTION 'ROLLBACK_OK:%', v_rows;
    EXCEPTION WHEN OTHERS THEN
        RESET ROLE;
        IF SQLERRM LIKE 'ROLLBACK_OK:1' THEN
            INSERT INTO _resultado_testes VALUES (
                'TP-09', 'Positivo', 'core', 'silvipro_admin_org', 'E02-P10 (gestao participacao propria org)',
                'Admin atualiza participacao na propria organizacao IAPS (1 linha)',
                'Atualizacao permitida dentro da organizacao 1 (1 linha afetada)',
                'APROVADO'
            );
        ELSE
            INSERT INTO _resultado_testes VALUES ('TP-09', 'Positivo', 'core', 'silvipro_admin_org', 'E02-P10', '1 linha', SQLERRM, 'REPROVADO');
        END IF;
    END;
END;
$$;

-- ============================================================================
-- PARTE B: TESTES NEGATIVOS (TN-01 a TN-15)
-- ============================================================================

-- TN-01: Operador (Joao) tenta aprovar/conferir proprio trabalho em P06 (E03-P07 / GRANT)
DO $$
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_operador;
        SET LOCAL app.current_pessoa_id = '3';
        SET LOCAL app.current_organizacao_id = '1';

        INSERT INTO p06_operacao.conferencia_execucao
            (atividade_id, registro_execucao_id, conferente_id, criterio_aplicado, resultado, fundamento_decisao)
        VALUES (2, 3, 3, 'Auto-aprovacao indevida', 'concluida', 'Tentativa do operador');

        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-01', 'Negativo', 'P06', 'silvipro_operador', 'E03-P07 / R049', 'Bloqueado (permission denied)', 'ERRO: insercao foi permitida', 'REPROVADO');
    EXCEPTION WHEN insufficient_privilege THEN
        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-01', 'Negativo', 'P06', 'silvipro_operador', 'E03-P07 / R049 (operador nao confere)', 'Bloqueio por permission denied', SQLERRM, 'APROVADO');
    END;
END;
$$;

-- TN-02: Gestora (Helena) tenta validar versao de orientacao tecnica (E02-P09 / E02-P17)
DO $$
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_gestor;
        SET LOCAL app.current_pessoa_id = '1';
        SET LOCAL app.current_organizacao_id = '1';

        UPDATE core.versao_orientacao SET status = 'validada' WHERE versao_orientacao_id = 2;

        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-02', 'Negativo', 'core/P06', 'silvipro_gestor', 'E02-P17', 'Bloqueado', 'ERRO: permitido', 'REPROVADO');
    EXCEPTION WHEN insufficient_privilege THEN
        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-02', 'Negativo', 'core/P06', 'silvipro_gestor', 'E02-P17 (gestor nao valida orientacao)', 'Bloqueio por permission denied', SQLERRM, 'APROVADO');
    END;
END;
$$;

-- TN-03: Produtor (Rafael) tenta consultar parecer veterinario integral em P14 (TR-06 / GRANT)
DO $$
DECLARE v_cnt INT;
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_produtor;
        SET LOCAL app.current_pessoa_id = '5';
        SET LOCAL app.current_organizacao_id = '1';

        SELECT COUNT(*) INTO v_cnt FROM p14_veterinario.parecer_veterinario;

        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-03', 'Negativo', 'P14', 'silvipro_produtor', 'TR-06 / E08-P12', 'Bloqueado', format('ERRO: leu %s linhas', v_cnt), 'REPROVADO');
    EXCEPTION WHEN insufficient_privilege THEN
        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-03', 'Negativo', 'P14', 'silvipro_produtor', 'TR-06 (produtor sem acesso direto a P14)', 'Bloqueio por permission denied', SQLERRM, 'APROVADO');
    END;
END;
$$;

-- TN-04: Admin Organizacional (Lucas) tenta alterar conteudo tecnico (atividade_manejo) (E02-P09 / E02-P17)
DO $$
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_admin_org;
        SET LOCAL app.current_pessoa_id = '8';
        SET LOCAL app.current_organizacao_id = '1';

        UPDATE core.atividade_manejo SET status = 'concluida' WHERE atividade_id = 5;

        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-04', 'Negativo', 'core', 'silvipro_admin_org', 'E02-P17', 'Bloqueado', 'ERRO: permitido', 'REPROVADO');
    EXCEPTION WHEN insufficient_privilege THEN
        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-04', 'Negativo', 'core', 'silvipro_admin_org', 'E02-P17 (admin nao edita conteudo tecnico)', 'Bloqueio por permission denied', SQLERRM, 'APROVADO');
    END;
END;
$$;

-- TN-05: Produtor (Rafael) tenta acessar/inserir dados em propriedade alheia UP-02 (RLS - E02-P15 / E05-P05)
DO $$
DECLARE v_lidas INT;
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_produtor;
        SET LOCAL app.current_pessoa_id = '5';
        SET LOCAL app.current_organizacao_id = '1';

        SELECT COUNT(*) INTO v_lidas FROM p16_solicitacoes.solicitacao_atendimento WHERE unidade_id = 2;
        -- Tenta tambem inserir em unidade alheia UP-02 (deve falhar por RLS WITH CHECK)
        INSERT INTO p16_solicitacoes.solicitacao_atendimento
            (organizacao_id, unidade_id, codigo, solicitante_pessoa_id, contato_solicitante, motivo, urgencia_percebida)
        VALUES (1, 2, 'SOL-INVASAO-UP02', 5, 'teste', 'Tentativa indevida em UP-02', 'baixa');

        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-05', 'Negativo', 'P16', 'silvipro_produtor', 'E02-P15 / RLS', '0 lidas e erro RLS no INSERT', 'ERRO: insercao permitida', 'REPROVADO');
    EXCEPTION WHEN insufficient_privilege THEN
        RESET ROLE;
        INSERT INTO _resultado_testes VALUES (
            'TN-05', 'Negativo', 'P16', 'silvipro_produtor', 'E02-P15 / RLS (isolamento entre unidades)',
            'SELECT retorna 0 linhas da UP-02 e INSERT bloqueado por policy RLS',
            format('SELECT UP-02=%s linhas; INSERT bloqueado: %s', v_lidas, SQLERRM),
            CASE WHEN v_lidas = 0 THEN 'APROVADO' ELSE 'REPROVADO' END
        );
    END;
END;
$$;

-- TN-06: Participacao suspensa (Tiago [pessoa 10]) tenta consultar atividades (E02-P28 / RLS)
DO $$
DECLARE v_visiveis INT;
BEGIN
    SET LOCAL ROLE silvipro_operador;
    SET LOCAL app.current_pessoa_id = '10';
    SET LOCAL app.current_organizacao_id = '1';

    SELECT COUNT(*) INTO v_visiveis FROM core.atividade_manejo;
    RESET ROLE;

    INSERT INTO _resultado_testes VALUES (
        'TN-06', 'Negativo', 'P06', 'silvipro_operador (suspenso)', 'E02-P28 (desligamento/suspensao bloqueia RLS)',
        '0 linhas visiveis para participacao suspensa, preservando autoria historica',
        format('Retornou %s linhas para pessoa_id=10 (status=suspensa)', v_visiveis),
        CASE WHEN v_visiveis = 0 THEN 'APROVADO' ELSE 'REPROVADO' END
    );
END;
$$;

-- TN-07: Tentativa de DELETE em tabela operacional por tecnico (DN-G09 / GRANT)
DO $$
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_tecnico;
        SET LOCAL app.current_pessoa_id = '2';
        SET LOCAL app.current_organizacao_id = '1';

        DELETE FROM p06_operacao.conferencia_execucao WHERE conferencia_id = 1;

        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-07', 'Negativo', 'P06', 'silvipro_tecnico', 'DN-G09', 'Bloqueado', 'ERRO: delete permitido', 'REPROVADO');
    EXCEPTION WHEN insufficient_privilege THEN
        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-07', 'Negativo', 'P06', 'silvipro_tecnico', 'DN-G09 (proibicao de DELETE de historico)', 'Bloqueio por permission denied', SQLERRM, 'APROVADO');
    END;
END;
$$;

-- TN-08: Chave primaria duplicada e chave estrangeira inexistente (integridade relacional)
DO $$
DECLARE v_pk_ok BOOLEAN := FALSE; v_fk_ok BOOLEAN := FALSE; v_msg TEXT := '';
BEGIN
    BEGIN
        INSERT INTO core.organizacao (organizacao_id, codigo, nome, tipo) VALUES (1, 'DUP', 'Duplicada', 'instituto');
    EXCEPTION WHEN unique_violation THEN
        v_pk_ok := TRUE;
        v_msg := 'PK: ' || SQLERRM;
    END;

    BEGIN
        INSERT INTO core.area_manejo (unidade_id, codigo, nome, tipo_area) VALUES (99999, 'AREA-X', 'Invalida', 'piquete');
    EXCEPTION WHEN foreign_key_violation THEN
        v_fk_ok := TRUE;
        v_msg := v_msg || ' | FK: ' || SQLERRM;
    END;

    INSERT INTO _resultado_testes VALUES (
        'TN-08', 'Negativo', 'core', 'postgres (integridade)', 'PK duplicada e FK inexistente',
        'Erro unique_violation (PK) e foreign_key_violation (FK)',
        v_msg,
        CASE WHEN v_pk_ok AND v_fk_ok THEN 'APROVADO' ELSE 'REPROVADO' END
    );
END;
$$;

-- TN-09: Violacao de CHECK (quantidade negativa - DN-G07)
DO $$
BEGIN
    BEGIN
        INSERT INTO p12_mudas.item_entrega (entrega_id, especie_declarada, quantidade_declarada, condicao_observada)
        VALUES (1, 'Especie Teste', -10, 'Invalido');
        INSERT INTO _resultado_testes VALUES ('TN-09', 'Negativo', 'P12', 'postgres', 'DN-G07 (CHECK >= 0)', 'Erro check_violation', 'ERRO: permitido', 'REPROVADO');
    EXCEPTION WHEN check_violation THEN
        INSERT INTO _resultado_testes VALUES ('TN-09', 'Negativo', 'P12', 'postgres', 'DN-G07 (CHECK quantidade >= 0)', 'Erro check_violation', SQLERRM, 'APROVADO');
    END;
END;
$$;

-- TN-10: RN-P06-05 - Reabrir atividade concluida e cancelar atividade aguardando_conferencia
DO $$
DECLARE v_reab BOOLEAN := FALSE; v_canc BOOLEAN := FALSE; v_msg TEXT := '';
BEGIN
    BEGIN
        UPDATE core.atividade_manejo SET status = 'planejada' WHERE atividade_id = 1;
    EXCEPTION WHEN raise_exception THEN
        v_reab := TRUE;
        v_msg := 'Reabertura: ' || SQLERRM;
    END;

    BEGIN
        UPDATE core.atividade_manejo SET status = 'cancelada', motivo_cancelamento = 'Tentativa ocultar divergencia' WHERE atividade_id = 2;
    EXCEPTION WHEN raise_exception THEN
        v_canc := TRUE;
        v_msg := v_msg || ' | Cancelamento: ' || SQLERRM;
    END;

    INSERT INTO _resultado_testes VALUES (
        'TN-10', 'Negativo', 'P06', 'postgres (trigger)', 'RN-P06-05 (nao reabrir / nao cancelar em conferencia)',
        'Bloqueio das duas transicoes proibidas pela trigger',
        v_msg,
        CASE WHEN v_reab AND v_canc THEN 'APROVADO' ELSE 'REPROVADO' END
    );
END;
$$;

-- TN-11: DN-P06-08 - Concluir ATIV-02 (orientacao retirada) SEM parecer da RT Camila
DO $$
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_tecnico;
        SET LOCAL app.current_pessoa_id = '2';
        SET LOCAL app.current_organizacao_id = '1';

        INSERT INTO p06_operacao.conferencia_execucao
            (atividade_id, registro_execucao_id, conferente_id, criterio_aplicado, resultado, fundamento_decisao)
        VALUES (2, 3, 2, 'Criterio poda', 'concluida', 'Tentativa de concluir sem parecer da RT apos retirada');

        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-11', 'Negativo', 'P06', 'silvipro_tecnico', 'DN-P06-08', 'Bloqueado', 'ERRO: permitido', 'REPROVADO');
    EXCEPTION WHEN raise_exception THEN
        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-11', 'Negativo', 'P06', 'silvipro_tecnico', 'DN-P06-08 (orientacao retirada exige parecer RT)', 'Bloqueio pela trigger de conferencia', SQLERRM, 'APROVADO');
    END;
END;
$$;

-- TN-12: RN-P12-02 & DN-P12-04 - Usar mudas de item divergente e exceder saldo conferido disponivel
DO $$
DECLARE v_div BOOLEAN := FALSE; v_exc BOOLEAN := FALSE; v_msg TEXT := '';
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_operador;
        SET LOCAL app.current_pessoa_id = '3';
        SET LOCAL app.current_organizacao_id = '1';
        INSERT INTO p12_mudas.uso_muda_atividade (item_entrega_id, atividade_id, area_id, quantidade_utilizada, data_aplicacao, registrador_id)
        VALUES (2, 5, 1, 10, CURRENT_DATE, 3);
    EXCEPTION WHEN raise_exception THEN
        v_div := TRUE;
        v_msg := 'Divergente: ' || SQLERRM;
    END;
    RESET ROLE;

    BEGIN
        SET LOCAL ROLE silvipro_operador;
        SET LOCAL app.current_pessoa_id = '3';
        SET LOCAL app.current_organizacao_id = '1';
        INSERT INTO p12_mudas.uso_muda_atividade (item_entrega_id, atividade_id, area_id, quantidade_utilizada, data_aplicacao, registrador_id)
        VALUES (1, 5, 1, 200, CURRENT_DATE, 3); -- 300 + 200 = 500 > 480!
    EXCEPTION WHEN raise_exception THEN
        v_exc := TRUE;
        v_msg := v_msg || ' | Excesso: ' || SQLERRM;
    END;
    RESET ROLE;

    INSERT INTO _resultado_testes VALUES (
        'TN-12', 'Negativo', 'P12', 'silvipro_operador', 'RN-P12-02 / DN-P12-04 (item divergente e saldo)',
        'Bloqueio do uso de item divergente e bloqueio de excesso acima de 480 mudas',
        v_msg,
        CASE WHEN v_div AND v_exc THEN 'APROVADO' ELSE 'REPROVADO' END
    );
END;
$$;

-- TN-13: DN-P14-05 / E08-P07 - Liberar ATIV-04 sobre Lote B01 com restricao veterinaria vigente
DO $$
BEGIN
    BEGIN
        SET LOCAL ROLE silvipro_gestor;
        SET LOCAL app.current_pessoa_id = '1';
        SET LOCAL app.current_organizacao_id = '1';

        INSERT INTO p06_operacao.liberacao_atividade
            (atividade_id, versao_orientacao_id, numero_liberacao, confirmacao_tecnica_ok, tecnico_verificador_id,
             data_confirmacao_tecnica, confirmacao_operacional_ok, gestor_liberador_id)
        VALUES (4, 3, 1, TRUE, 2, NOW(), TRUE, 1);

        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-13', 'Negativo', 'P14 / P06', 'silvipro_gestor', 'DN-P14-05', 'Bloqueado', 'ERRO: liberou com restricao', 'REPROVADO');
    EXCEPTION WHEN raise_exception THEN
        RESET ROLE;
        INSERT INTO _resultado_testes VALUES ('TN-13', 'Negativo', 'P14 / P06', 'silvipro_gestor', 'DN-P14-05 / E08-P07 (restricao vet bloqueia P06)', 'Bloqueio pela trigger de liberacao', SQLERRM, 'APROVADO');
    END;
END;
$$;

-- TN-14: RN-P14-03 - Alterar conclusao de manifestacao de parecer ja emitida
DO $$
BEGIN
    BEGIN
        UPDATE p14_veterinario.manifestacao_parecer
        SET conclusao = 'Alteracao silenciosa indevida'
        WHERE manifestacao_id = 1;

        INSERT INTO _resultado_testes VALUES ('TN-14', 'Negativo', 'P14', 'postgres (trigger)', 'RN-P14-03', 'Bloqueado', 'ERRO: alteracao permitida', 'REPROVADO');
    EXCEPTION WHEN raise_exception THEN
        INSERT INTO _resultado_testes VALUES ('TN-14', 'Negativo', 'P14', 'postgres (trigger)', 'RN-P14-03 (imutabilidade de parecer)', 'Bloqueio pela trigger de imutabilidade', SQLERRM, 'APROVADO');
    END;
END;
$$;

-- TN-15: DN-P16-01 & DN-P16-04 - Cancelar solicitacao encaminhada e criar ciclo de duplicidade
DO $$
DECLARE v_canc BOOLEAN := FALSE; v_ciclo BOOLEAN := FALSE; v_msg TEXT := '';
BEGIN
    BEGIN
        UPDATE p16_solicitacoes.solicitacao_atendimento
        SET status = 'cancelada', motivo_encerramento = 'Tentativa cancelar apos encaminhamento'
        WHERE solicitacao_id = 1;
    EXCEPTION WHEN raise_exception THEN
        v_canc := TRUE;
        v_msg := 'Cancelamento: ' || SQLERRM;
    END;

    BEGIN
        -- SOL-02 ja aponta para SOL-01; apontar SOL-01 para SOL-02 cria ciclo A -> B -> A
        UPDATE p16_solicitacoes.solicitacao_atendimento
        SET status = 'duplicada', solicitacao_referencia_id = 2
        WHERE solicitacao_id = 1;
    EXCEPTION WHEN raise_exception THEN
        v_ciclo := TRUE;
        v_msg := v_msg || ' | Ciclo: ' || SQLERRM;
    END;

    INSERT INTO _resultado_testes VALUES (
        'TN-15', 'Negativo', 'P16', 'postgres (trigger)', 'DN-P16-01 / DN-P16-04 (cancelamento e ciclo)',
        'Bloqueio de cancelamento pos-encaminhamento e bloqueio de ciclo A->B->A',
        v_msg,
        CASE WHEN v_canc AND v_ciclo THEN 'APROVADO' ELSE 'REPROVADO' END
    );
END;
$$;

-- ============================================================================
-- EXIBICAO FINAL DA MATRIZ DE RESULTADOS DOS 24 TESTES (TP-01..TP-09, TN-01..TN-15)
-- ============================================================================
SELECT id_teste, categoria, modelo, papel, regra, situacao, left(obtido, 120) AS resumo_obtido
FROM _resultado_testes
ORDER BY categoria DESC, id_teste;

SELECT
    COUNT(*)                                           AS total_testes,
    COUNT(*) FILTER (WHERE situacao = 'APROVADO')      AS aprovados,
    COUNT(*) FILTER (WHERE situacao = 'REPROVADO')     AS reprovados
FROM _resultado_testes;
