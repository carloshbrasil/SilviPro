-- ============================================================================
-- PROJETO ACADEMICO DE BANCO DE DADOS - SILVIPRO (P06, P12, P14 e P16)
-- Arquivo: sql/06_consultas_manipulacao.sql
-- Objetivo: Exemplos praticos completos de manipulacao e consulta SQL no
--           contexto real do SilviPro (Secao 12): SELECT, INSERT, UPDATE,
--           DELETE, JOIN, WHERE, ORDER BY, GROUP BY, agregacoes, subconsultas,
--           transacoes (BEGIN, COMMIT, ROLLBACK) e movimentacao/transferencia.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- OPERACAO 01 [SELECT + JOIN + WHERE + ORDER BY]
-- Modelo: P06 | Papel: silvipro_tecnico (Marcelo Costa)
-- Objetivo: Consultar todas as atividades de manejo da UP-01 com suas
--           respectivas orientacoes, execucoes e conferencias, ordenadas por prazo.
-- ----------------------------------------------------------------------------
SELECT
    a.codigo                    AS atividade,
    u.nome                      AS unidade,
    ar.nome                     AS area_manejo,
    vo.codigo_orientacao        AS orientacao,
    vo.status                   AS status_orientacao,
    a.status                    AS status_atividade,
    a.prazo_previsto,
    re.tipo_execucao,
    re.quantidade_realizada,
    re.unidade_medida,
    ce.resultado                AS resultado_conferencia
FROM core.atividade_manejo a
JOIN core.unidade_produtiva u              ON u.unidade_id           = a.unidade_id
LEFT JOIN core.area_manejo ar              ON ar.area_id             = a.area_id
LEFT JOIN core.versao_orientacao vo        ON vo.versao_orientacao_id = a.versao_orientacao_id
LEFT JOIN p06_operacao.registro_execucao re ON re.atividade_id       = a.atividade_id
LEFT JOIN p06_operacao.conferencia_execucao ce ON ce.registro_execucao_id = re.registro_execucao_id
WHERE u.codigo = 'UP-01'
ORDER BY a.prazo_previsto ASC, re.inicio_real ASC;

-- ----------------------------------------------------------------------------
-- OPERACAO 02 [GROUP BY + FUNCOES DE AGREGACAO (COUNT, SUM, COALESCE)]
-- Modelo: P12 | Papel: silvipro_tecnico (Marcelo Costa)
-- Objetivo: Consolidar por fornecedor e especie a quantidade declarada,
--           quantidade conferida disponivel e quantidade efetivamente aplicada
--           em campo, demonstrando a separacao entre declaracao e verificacao (RN-P12-01).
-- ----------------------------------------------------------------------------
SELECT
    f.nome_viveiro                                   AS fornecedor,
    ie.especie_declarada,
    COUNT(DISTINCT ie.item_entrega_id)               AS qtd_itens_recebidos,
    SUM(ie.quantidade_declarada)                     AS total_declarado,
    COALESCE(SUM(ie.quantidade_conferida_disponivel), 0) AS total_conferido_disponivel,
    COALESCE(SUM(um.quantidade_utilizada), 0)        AS total_aplicado_campo
FROM p12_mudas.fornecedor f
JOIN p12_mudas.entrega_mudas e       ON e.fornecedor_id   = f.fornecedor_id
JOIN p12_mudas.item_entrega ie       ON ie.entrega_id     = e.entrega_id
LEFT JOIN p12_mudas.uso_muda_atividade um ON um.item_entrega_id = ie.item_entrega_id
GROUP BY f.nome_viveiro, ie.especie_declarada
ORDER BY total_conferido_disponivel DESC;

-- ----------------------------------------------------------------------------
-- OPERACAO 03 [SUBCONSULTA CORRELACIONADA + INTEGRACAO P14 <-> P06]
-- Modelo: P14 / P06 | Papel: silvipro_gestor (Helena Duarte)
-- Objetivo: Identificar atividades planejadas ou suspensas vinculadas a lotes
--           animais que possuem restricao veterinaria vigente (DN-P14-05).
-- ----------------------------------------------------------------------------
SELECT
    a.codigo             AS atividade_bloqueada,
    a.status             AS status_atividade,
    la.codigo_lote,
    la.categoria,
    (
        SELECT rv.descricao_restricao
        FROM p14_veterinario.restricao_veterinaria rv
        WHERE rv.lote_animal_id = a.lote_animal_id
          AND rv.status = 'vigente'
        LIMIT 1
    ) AS restricao_vigente
FROM core.atividade_manejo a
JOIN core.lote_animal la ON la.lote_animal_id = a.lote_animal_id
WHERE EXISTS (
    SELECT 1
    FROM p14_veterinario.restricao_veterinaria rv
    WHERE rv.lote_animal_id = a.lote_animal_id
      AND rv.status = 'vigente'
)
ORDER BY a.prazo_previsto;

-- ----------------------------------------------------------------------------
-- OPERACAO 04 [JOIN MULTIPLO + SUBCONSULTA + INTEGRACAO P16 <-> P03/P07]
-- Modelo: P16 | Papel: silvipro_gestor (Helena Duarte)
-- Objetivo: Listar solicitacoes de atendimento, sua triagem, decisao institucional,
--           total de encaminhamentos e eventual pedido de referencia de duplicidade.
-- ----------------------------------------------------------------------------
SELECT
    s.codigo                      AS solicitacao,
    p_sol.nome_completo           AS solicitante,
    s.urgencia_percebida,
    s.prioridade_atribuida,
    s.status,
    s_ref.codigo                  AS referencia_duplicidade,
    d.tipo_decisao,
    (SELECT COUNT(*) FROM p16_solicitacoes.encaminhamento_atendimento e WHERE e.solicitacao_id = s.solicitacao_id) AS qtd_encaminhamentos,
    (SELECT COUNT(*) FROM p16_solicitacoes.providencia_protetiva_urgente pp WHERE pp.solicitacao_id = s.solicitacao_id) AS qtd_protecoes_urgentes
FROM p16_solicitacoes.solicitacao_atendimento s
JOIN core.pessoa p_sol ON p_sol.pessoa_id = s.solicitante_pessoa_id
LEFT JOIN p16_solicitacoes.solicitacao_atendimento s_ref ON s_ref.solicitacao_id = s.solicitacao_referencia_id
LEFT JOIN p16_solicitacoes.decisao_atendimento d         ON d.solicitacao_id       = s.solicitacao_id
ORDER BY s.data_solicitacao DESC;

-- ----------------------------------------------------------------------------
-- OPERACAO 05 [TRANSACAO COM INSERT + UPDATE + COMMIT]
-- Modelo: P16 | Papel: silvipro_produtor (Rafael Souza)
-- Objetivo: Rafael responde ao pedido de complemento da SOL-2026-003 (RN-P16-02),
--           inserindo registro de complemento dentro de uma transacao atomica.
-- ----------------------------------------------------------------------------
BEGIN;
    SET LOCAL ROLE silvipro_produtor;
    SET LOCAL app.current_pessoa_id = '5';
    SET LOCAL app.current_organizacao_id = '1';

    INSERT INTO p16_solicitacoes.complemento_solicitacao
        (solicitacao_id, tipo, autor_pessoa_id, registrador_id, conteudo)
    VALUES
        (3, 'resposta', 5, 5, 'Cerca rompida em 15 metros na cabeceira sul; nenhuma muda foi pisoteada gracas ao isolamento imediato.')
    RETURNING complemento_id, solicitacao_id, tipo, registrado_em;
COMMIT;

-- ----------------------------------------------------------------------------
-- OPERACAO 06 [TRANSACAO COM MOVIMENTACAO / APLICACAO DE MUDAS + ROLLBACK]
-- Modelo: P12 <-> P06 | Papel: silvipro_operador (Joao Batista Ferreira)
-- Objetivo: Demonstrar transacao atomica registrando inicio de execucao da
--           ATIV-2026-005 (liberada) e aplicacao de 150 mudas conferidas do
--           item 1 (saldo disponivel 180 -> passa a 30), revertida com ROLLBACK
--           para manter a base limpa apos a demonstracao.
-- ----------------------------------------------------------------------------
BEGIN;
    SET LOCAL ROLE silvipro_operador;
    SET LOCAL app.current_pessoa_id = '3';
    SET LOCAL app.current_organizacao_id = '1';

    -- 1. Atualiza status da atividade liberada para em_execucao
    UPDATE core.atividade_manejo
    SET status = 'em_execucao'
    WHERE atividade_id = 5;

    -- 2. Registra o periodo real de execucao vinculado a liberacao vigente (liberacao_id = 5)
    INSERT INTO p06_operacao.registro_execucao
        (atividade_id, liberacao_id, versao_orientacao_usada_id, tipo_execucao,
         inicio_real, descricao_realizado, quantidade_realizada, unidade_medida,
         executor_principal_id, registrador_id)
    VALUES
        (5, 5, 1, 'servico_novo', NOW(), 'Plantio complementar na faixa sul do Talhao 1.',
         150, 'mudas', 3, 3);

    -- 3. Registra o uso efetivo de 150 mudas conferidas do item 1 (dentro do saldo de 180)
    INSERT INTO p12_mudas.uso_muda_atividade
        (item_entrega_id, atividade_id, area_id, quantidade_utilizada, unidade_medida, data_aplicacao, registrador_id)
    VALUES
        (1, 5, 1, 150, 'mudas', CURRENT_DATE, 3);

    -- Conferencia do saldo atualizado dentro da transacao
    SELECT codigo_entrega, especie_declarada, quantidade_conferida_disponivel,
           total_utilizado_campo, saldo_conferido_nao_aplicado
    FROM p12_mudas.vw_saldo_uso_mudas_conferidas
    WHERE item_entrega_id = 1;
ROLLBACK;

-- ----------------------------------------------------------------------------
-- OPERACAO 07 [TRANSFERENCIA DE RESPONSABILIDADE PRESERVANDO HISTORICO (DN-P16-05)]
-- Modelo: P16 | Papel: silvipro_tecnico / administrador de demonstracao
-- Objetivo: Demonstrar que a mudanca de responsavel tecnico na triagem encerra
--           a vigencia da triagem anterior sem apaga-la, inserindo novo registro
--           em transacao atomica (demonstracao revertida com ROLLBACK).
-- ----------------------------------------------------------------------------
BEGIN;
    -- Encerra vigencia da triagem anterior da SOL-2026-003 preservando historico
    UPDATE p16_solicitacoes.triagem_atendimento
    SET vigente = FALSE
    WHERE triagem_id = 3;

    -- Insere novo registro de triagem assumido por Camila (participacao 4)
    INSERT INTO p16_solicitacoes.triagem_atendimento
        (solicitacao_id, tecnico_responsavel_id, vigente, analise_preliminar)
    VALUES
        (3, 4, TRUE, 'Reavaliacao tecnica apos complemento do produtor: recomenda-se encaminhar manutencao de cerca.');

    SELECT triagem_id, solicitacao_id, tecnico_responsavel_id, vigente, analise_preliminar
    FROM p16_solicitacoes.triagem_atendimento
    WHERE solicitacao_id = 3
    ORDER BY triagem_id;
ROLLBACK;

-- ----------------------------------------------------------------------------
-- OPERACAO 08 [DELETE CONTROLADO DE REGISTRO TEMPORARIO EM TRANSACAO]
-- Modelo: P16 | Papel: Administrador (manutencao/teste controlado)
-- Objetivo: Demonstrar comando DELETE em registro temporario sem violar
--           integridade referencial nem excluir historico oficial (DN-G09).
-- ----------------------------------------------------------------------------
BEGIN;
    INSERT INTO p16_solicitacoes.complemento_solicitacao
        (solicitacao_id, tipo, autor_pessoa_id, registrador_id, conteudo)
    VALUES
        (3, 'resposta', 5, 5, 'Registro de teste temporario para demonstracao de DELETE controlado.');

    DELETE FROM p16_solicitacoes.complemento_solicitacao
    WHERE conteudo = 'Registro de teste temporario para demonstracao de DELETE controlado.'
    RETURNING complemento_id, conteudo;
ROLLBACK;
