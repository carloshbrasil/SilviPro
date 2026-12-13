-- Operacao 01 (P06): atividades da UP-01 com orientacao, execucao e conferencia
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

-- Operacao 02 (P12): declarado vs conferido vs aplicado por fornecedor e especie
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

-- Operacao 03 (P14 -> P06): atividades bloqueadas por restricao veterinaria vigente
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

-- Operacao 04 (P16): solicitacoes, duplicidades, decisoes e encaminhamentos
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

-- Operacao 05 (P16): produtor responde complemento da SOL-2026-003 (COMMIT)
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

-- Operacao 06 (P12 -> P06): inicio de execucao da ATIV-05 e uso de 150 mudas (ROLLBACK)
BEGIN;
    SET LOCAL ROLE silvipro_operador;
    SET LOCAL app.current_pessoa_id = '3';
    SET LOCAL app.current_organizacao_id = '1';

    UPDATE core.atividade_manejo
    SET status = 'em_execucao'
    WHERE atividade_id = 5;

    INSERT INTO p06_operacao.registro_execucao
        (atividade_id, liberacao_id, versao_orientacao_usada_id, tipo_execucao,
         inicio_real, descricao_realizado, quantidade_realizada, unidade_medida,
         executor_principal_id, registrador_id)
    VALUES
        (5, 5, 1, 'servico_novo', NOW(), 'Plantio complementar na faixa sul do Talhao 1.',
         150, 'mudas', 3, 3);

    INSERT INTO p12_mudas.uso_muda_atividade
        (item_entrega_id, atividade_id, area_id, quantidade_utilizada, unidade_medida, data_aplicacao, registrador_id)
    VALUES
        (1, 5, 1, 150, 'mudas', CURRENT_DATE, 3);

    SELECT codigo_entrega, especie_declarada, quantidade_conferida_disponivel,
           total_utilizado_campo, saldo_conferido_nao_aplicado
    FROM p12_mudas.vw_saldo_uso_mudas_conferidas
    WHERE item_entrega_id = 1;
ROLLBACK;

-- Operacao 07 (P16): transferencia de responsavel tecnico na triagem preservando historico (ROLLBACK)
BEGIN;
    UPDATE p16_solicitacoes.triagem_atendimento
    SET vigente = FALSE
    WHERE triagem_id = 3;

    INSERT INTO p16_solicitacoes.triagem_atendimento
        (solicitacao_id, tecnico_responsavel_id, vigente, analise_preliminar)
    VALUES
        (3, 4, TRUE, 'Reavaliacao tecnica apos complemento do produtor: recomenda-se encaminhar manutencao de cerca.');

    SELECT triagem_id, solicitacao_id, tecnico_responsavel_id, vigente, analise_preliminar
    FROM p16_solicitacoes.triagem_atendimento
    WHERE solicitacao_id = 3
    ORDER BY triagem_id;
ROLLBACK;

-- Operacao 08 (P16): DELETE controlado de registro temporario em transacao (ROLLBACK)
BEGIN;
    INSERT INTO p16_solicitacoes.complemento_solicitacao
        (solicitacao_id, tipo, autor_pessoa_id, registrador_id, conteudo)
    VALUES
        (3, 'resposta', 5, 5, 'Registro de teste temporario para demonstracao de DELETE controlado.');

    DELETE FROM p16_solicitacoes.complemento_solicitacao
    WHERE conteudo = 'Registro de teste temporario para demonstracao de DELETE controlado.'
    RETURNING complemento_id, conteudo;
ROLLBACK;
