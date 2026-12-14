-- Execute um bloco por vez; blocos 08 a 12 geram erros propositais de seguranca/regras

-- Bloco 01: visao geral da arquitetura (5 schemas / 42 tabelas)
SELECT
    table_schema AS schema_silvipro,
    COUNT(*)     AS quantidade_tabelas
FROM information_schema.tables
WHERE table_type = 'BASE TABLE'
  AND table_schema IN ('core', 'p06_operacao', 'p12_mudas', 'p14_veterinario', 'p16_solicitacoes')
GROUP BY table_schema
ORDER BY table_schema;

-- Bloco 02 (P06): historico de execucao, retrabalho e conferencia da ATIV-2026-001
SELECT
    a.codigo              AS atividade,
    a.status              AS status_final,
    re.tipo_execucao,
    re.quantidade_realizada,
    re.unidade_medida,
    ce.resultado          AS resultado_conferencia,
    ce.fundamento_decisao
FROM core.atividade_manejo a
JOIN p06_operacao.registro_execucao re    ON re.atividade_id        = a.atividade_id
JOIN p06_operacao.conferencia_execucao ce ON ce.registro_execucao_id = re.registro_execucao_id
WHERE a.codigo = 'ATIV-2026-001'
ORDER BY re.inicio_real;

-- Bloco 03 (P12): declarado vs conferido vs saldo disponivel
SELECT * FROM p12_mudas.vw_saldo_uso_mudas_conferidas ORDER BY item_entrega_id;

-- Bloco 04 (P14): parecer externo com retificacao encadeada
SELECT
    pv.codigo                 AS parecer,
    p_aut.nome_completo       AS autora_externa,
    p_reg.nome_completo       AS registrador_interno,
    mp.numero_emissao,
    mp.manifestacao_anterior_id,
    mp.vigente,
    mp.conclusao
FROM p14_veterinario.parecer_veterinario pv
JOIN p14_veterinario.manifestacao_parecer mp  ON mp.parecer_id = pv.parecer_id
JOIN core.pessoa p_aut                        ON p_aut.pessoa_id = pv.autora_profissional_id
JOIN core.participacao_organizacional po_reg  ON po_reg.participacao_id = mp.registrador_id
JOIN core.pessoa p_reg                        ON p_reg.pessoa_id = po_reg.pessoa_id
ORDER BY mp.numero_emissao;

-- Bloco 05 (P16): triagem, duplicidade e encaminhamentos
SELECT * FROM p16_solicitacoes.vw_painel_triagem_encaminhamentos ORDER BY solicitacao_id;

-- Bloco 06 (RLS): produtor Rafael enxerga apenas UP-01
BEGIN;
    SET LOCAL ROLE silvipro_produtor;
    SET LOCAL app.current_pessoa_id = '5';
    SET LOCAL app.current_organizacao_id = '1';

    SELECT current_user AS papel_ativo;
    SELECT codigo, unidade_id, status, motivo FROM p16_solicitacoes.solicitacao_atendimento ORDER BY solicitacao_id;
ROLLBACK;

-- Bloco 07 (DML + ROLLBACK): operador inicia ATIV-05 e aplica 120 mudas dentro do saldo
BEGIN;
    SET LOCAL ROLE silvipro_operador;
    SET LOCAL app.current_pessoa_id = '3';
    SET LOCAL app.current_organizacao_id = '1';

    UPDATE core.atividade_manejo SET status = 'em_execucao' WHERE atividade_id = 5;
    INSERT INTO p12_mudas.uso_muda_atividade
        (item_entrega_id, atividade_id, area_id, quantidade_utilizada, unidade_medida, data_aplicacao, registrador_id)
    VALUES (1, 5, 1, 120, 'mudas', CURRENT_DATE, 3);

    SELECT codigo_entrega, quantidade_conferida_disponivel, total_utilizado_campo, saldo_conferido_nao_aplicado
    FROM p12_mudas.vw_saldo_uso_mudas_conferidas WHERE item_entrega_id = 1;
ROLLBACK;

-- Bloco 08 [erro esperado]: operador nao pode conferir proprio trabalho (GRANT)
BEGIN;
    SET LOCAL ROLE silvipro_operador;
    SET LOCAL app.current_pessoa_id = '3';
    SET LOCAL app.current_organizacao_id = '1';

    INSERT INTO p06_operacao.conferencia_execucao
        (atividade_id, registro_execucao_id, conferente_id, criterio_aplicado, resultado, fundamento_decisao)
    VALUES (2, 3, 3, 'Tentativa auto-aprovacao', 'concluida', 'Invalido');
ROLLBACK;

-- Bloco 09 [erro esperado]: gestora nao pode validar orientacao tecnica (GRANT)
BEGIN;
    SET LOCAL ROLE silvipro_gestor;
    SET LOCAL app.current_pessoa_id = '1';
    SET LOCAL app.current_organizacao_id = '1';

    UPDATE core.versao_orientacao SET status = 'validada' WHERE versao_orientacao_id = 2;
ROLLBACK;

-- Bloco 10 [erro esperado]: restricao veterinaria vigente (P14) bloqueia liberacao no P06 (trigger)
BEGIN;
    SET LOCAL ROLE silvipro_gestor;
    SET LOCAL app.current_pessoa_id = '1';
    SET LOCAL app.current_organizacao_id = '1';

    INSERT INTO p06_operacao.liberacao_atividade
        (atividade_id, versao_orientacao_id, numero_liberacao, confirmacao_tecnica_ok,
         tecnico_verificador_id, data_confirmacao_tecnica, confirmacao_operacional_ok, gestor_liberador_id)
    VALUES (4, 3, 1, TRUE, 2, NOW(), TRUE, 1);
ROLLBACK;

-- Bloco 11 [erro esperado]: item de mudas divergente bloqueado para uso em campo (trigger P12)
BEGIN;
    SET LOCAL ROLE silvipro_operador;
    SET LOCAL app.current_pessoa_id = '3';
    SET LOCAL app.current_organizacao_id = '1';

    INSERT INTO p12_mudas.uso_muda_atividade
        (item_entrega_id, atividade_id, area_id, quantidade_utilizada, data_aplicacao, registrador_id)
    VALUES (2, 5, 1, 10, CURRENT_DATE, 3);
ROLLBACK;

-- Bloco 12 [erro esperado]: atividade concluida nao pode ser reaberta (trigger P06)
BEGIN;
    UPDATE core.atividade_manejo SET status = 'planejada' WHERE atividade_id = 1;
ROLLBACK;

-- Bloco 13 (RLS): participacao suspensa (Tiago) ve 0 linhas preservando autoria historica
BEGIN;
    SET LOCAL ROLE silvipro_operador;
    SET LOCAL app.current_pessoa_id = '10';
    SET LOCAL app.current_organizacao_id = '1';
    SELECT COUNT(*) AS atividades_visiveis_por_tiago_suspenso FROM core.atividade_manejo;
ROLLBACK;

SELECT p.nome_completo, po.status AS status_participacao, ep.registro_execucao_id, ep.funcao_no_periodo
FROM p06_operacao.execucao_participante ep
JOIN core.participacao_organizacional po ON po.participacao_id = ep.participacao_id
JOIN core.pessoa p                       ON p.pessoa_id        = po.pessoa_id
WHERE p.pessoa_id = 10;

-- Bloco 14: verificacao final de volumetria (base intacta)
SELECT 'core.atividade_manejo'                AS tabela, COUNT(*) AS registros FROM core.atividade_manejo
UNION ALL SELECT 'p06_operacao.registro_execucao',       COUNT(*) FROM p06_operacao.registro_execucao
UNION ALL SELECT 'p12_mudas.item_entrega',               COUNT(*) FROM p12_mudas.item_entrega
UNION ALL SELECT 'p14_veterinario.manifestacao_parecer', COUNT(*) FROM p14_veterinario.manifestacao_parecer
UNION ALL SELECT 'p16_solicitacoes.solicitacao_atendimento', COUNT(*) FROM p16_solicitacoes.solicitacao_atendimento;
