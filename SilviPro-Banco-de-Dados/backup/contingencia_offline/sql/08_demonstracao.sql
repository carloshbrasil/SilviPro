-- ============================================================================
-- PROJETO ACADEMICO DE BANCO DE DADOS - SILVIPRO (P06, P12, P14 e P16)
-- Arquivo: sql/08_demonstracao.sql
-- Objetivo: Script exclusivo para a apresentacao pratica ao professor no
--           SQL Editor do Supabase (Secao 16.1).
-- Instrucoes: Execute UM BLOCO POR VEZ (selecione o bloco no SQL Editor e
--             clique em Run). Os blocos que demonstram erros esperados estao
--             isolados para nao interromper os demais passos.
-- ============================================================================

-- ============================================================================
-- BLOCO 01: VISAO GERAL DA ARQUITETURA E DADOS INTEGRADOS (P06, P12, P14, P16)
-- O que demonstrar: 5 schemas modulares, 42 tabelas e integracao entre os 4 modelos.
-- O que explicar:   Banco unico no Supabase separado por schemas, evitando
--                   duplicacao e preservando integridade referencial cruzada.
-- Resultado esperado: Lista dos 5 schemas com contagem exata de tabelas (total 42).
-- ============================================================================
SELECT
    table_schema AS schema_silvipro,
    COUNT(*)     AS quantidade_tabelas
FROM information_schema.tables
WHERE table_type = 'BASE TABLE'
  AND table_schema IN ('core', 'p06_operacao', 'p12_mudas', 'p14_veterinario', 'p16_solicitacoes')
GROUP BY table_schema
ORDER BY table_schema;

-- ============================================================================
-- BLOCO 02: CONSULTA INTEGRADA P06 (HISTORICO DE EXECUCAO, RETRABALHO E CONFERENCIA)
-- O que demonstrar: ATIV-2026-001 possui 2 execucoes (servico_novo + retrabalho),
--                   2 liberacoes e 2 conferencias, mantendo identidade unica.
-- Regra comprovada: RN-P06-02, RN-P06-03, DN-P06-02 e DN-P06-07.
-- Resultado esperado: 2 linhas para ATIV-2026-001 (1 devolvida_retrabalho e 1 concluida).
-- ============================================================================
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

-- ============================================================================
-- BLOCO 03: CONSULTA P12 (DECLARADO VS CONFERIDO E SALDO APLICADO EM CAMPO)
-- O que demonstrar: Separacao entre quantidade declarada pelo fornecedor (500),
--                   conferida disponivel (480) e aplicada na ATIV-01 (300),
--                   alem do item 2 marcado como divergente (0 disponivel).
-- Regra comprovada: RN-P12-01, RN-P12-02, DN-P12-04.
-- Resultado esperado: 4 itens com saldo exato (item 1 = 180 disponiveis).
-- ============================================================================
SELECT * FROM p12_mudas.vw_saldo_uso_mudas_conferidas ORDER BY item_entrega_id;

-- ============================================================================
-- BLOCO 04: CONSULTA P14 (PARECER EXTERNO COM RETIFICACAO E RESTRICAO VIGENTE)
-- O que demonstrar: Autoria profissional externa (Dra. Livia) separada do
--                   registrador (Marcelo), historico de emissoes (1 e 2) e
--                   restricao vigente sobre o Lote B01.
-- Regra comprovada: RN-P14-02, RN-P14-03, DD-P14.
-- Resultado esperado: 2 emissoes encadeadas + restricao vigente no Lote B01.
-- ============================================================================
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

-- ============================================================================
-- BLOCO 05: CONSULTA P16 (TRIAGEM, DUPLICIDADE E ENCAMINHAMENTOS INDEPENDENTES)
-- O que demonstrar: SOL-01 encaminhada para visita + ocorrencia; SOL-02 marcada
--                   como duplicada apontando SOL-01; SOL-03 com protecao urgente.
-- Regra comprovada: RN-P16-01, RN-P16-03, RN-P16-05, RN-P16-06.
-- Resultado esperado: 5 solicitacoes com status, prioridade e encaminhamentos.
-- ============================================================================
SELECT * FROM p16_solicitacoes.vw_painel_triagem_encaminhamentos ORDER BY solicitacao_id;

-- ============================================================================
-- BLOCO 06: ALTERNACAO DE PAPEL E ISOLAMENTO RLS (PRODUTOR RAFAEL - UP-01)
-- O que demonstrar: No SQL Editor, o papel padrao postgres ignora RLS. Ao usar
--                   SET LOCAL ROLE silvipro_produtor + app.current_pessoa_id='5',
--                   Rafael enxerga APENAS os registros da sua Fazenda (UP-01).
-- Regra comprovada: E02-P15, E05-P05 (Secao 10.3 e 10.5).
-- Resultado esperado: current_user = 'silvipro_produtor'; apenas UP-01 visivel (0 de UP-02).
-- ============================================================================
BEGIN;
    SET LOCAL ROLE silvipro_produtor;
    SET LOCAL app.current_pessoa_id = '5';
    SET LOCAL app.current_organizacao_id = '1';

    SELECT current_user AS papel_ativo;
    SELECT codigo, unidade_id, status, motivo FROM p16_solicitacoes.solicitacao_atendimento ORDER BY solicitacao_id;
ROLLBACK;

-- ============================================================================
-- BLOCO 07: OPERACAO AUTORIZADA EM TRANSACAO (INSERCAO + ATUALIZACAO + ROLLBACK)
-- O que demonstrar: Operador Joao inicia ATIV-2026-005 (liberada) e aplica
--                   120 mudas conferidas do item 1 (dentro do saldo de 180).
-- Regra comprovada: RN-P06-01 e DN-P12-04.
-- Resultado esperado: Operacoes aceitas, saldo cai de 180 para 60 e ROLLBACK restaura.
-- ============================================================================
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

-- ============================================================================
-- BLOCO 08 [ERRO ESPERADO]: OPERADOR TENTA CONFERIR PROPRIO TRABALHO (GRANT)
-- O que demonstrar: Joao (silvipro_operador) tenta inserir conferencia de execucao.
-- Regra comprovada: E03-P07 / R049 (principio do menor privilegio).
-- Resultado esperado: ERRO -> permission denied for table conferencia_execucao.
-- ============================================================================
BEGIN;
    SET LOCAL ROLE silvipro_operador;
    SET LOCAL app.current_pessoa_id = '3';
    SET LOCAL app.current_organizacao_id = '1';

    INSERT INTO p06_operacao.conferencia_execucao
        (atividade_id, registro_execucao_id, conferente_id, criterio_aplicado, resultado, fundamento_decisao)
    VALUES (2, 3, 3, 'Tentativa auto-aprovacao', 'concluida', 'Invalido');
ROLLBACK;

-- ============================================================================
-- BLOCO 09 [ERRO ESPERADO]: GESTORA TENTA VALIDAR ORIENTACAO TECNICA (GRANT)
-- O que demonstrar: Helena (silvipro_gestor) tenta aprovar versao de orientacao.
-- Regra comprovada: E02-P09 / E02-P17 (autoridade tecnica e exclusiva de Camila).
-- Resultado esperado: ERRO -> permission denied for table versao_orientacao.
-- ============================================================================
BEGIN;
    SET LOCAL ROLE silvipro_gestor;
    SET LOCAL app.current_pessoa_id = '1';
    SET LOCAL app.current_organizacao_id = '1';

    UPDATE core.versao_orientacao SET status = 'validada' WHERE versao_orientacao_id = 2;
ROLLBACK;

-- ============================================================================
-- BLOCO 10 [ERRO ESPERADO]: BLOQUEIO INTEGRADO P14 -> P06 (RESTRICAO VETERINARIA)
-- O que demonstrar: Gestora Helena tenta liberar ATIV-2026-004 sobre Lote B01,
--                   mas ha restricao veterinaria vigente da Dra. Livia.
-- Regra comprovada: DN-P14-05 / E08-P07 / E08-P15.
-- Resultado esperado: ERRO -> existe(m) 1 restricao(oes) veterinaria(s) vigente(s).
-- ============================================================================
BEGIN;
    SET LOCAL ROLE silvipro_gestor;
    SET LOCAL app.current_pessoa_id = '1';
    SET LOCAL app.current_organizacao_id = '1';

    INSERT INTO p06_operacao.liberacao_atividade
        (atividade_id, versao_orientacao_id, numero_liberacao, confirmacao_tecnica_ok,
         tecnico_verificador_id, data_confirmacao_tecnica, confirmacao_operacional_ok, gestor_liberador_id)
    VALUES (4, 3, 1, TRUE, 2, NOW(), TRUE, 1);
ROLLBACK;

-- ============================================================================
-- BLOCO 11 [ERRO ESPERADO]: BLOQUEIO P12 (USO DE MUDAS DIVERGENTES / EXCESSO)
-- O que demonstrar: Operador tenta plantar mudas do item 2 (situacao = divergente).
-- Regra comprovada: RN-P12-02 / DN-P12-05.
-- Resultado esperado: ERRO -> item de entrega 2 esta em situacao "divergente".
-- ============================================================================
BEGIN;
    SET LOCAL ROLE silvipro_operador;
    SET LOCAL app.current_pessoa_id = '3';
    SET LOCAL app.current_organizacao_id = '1';

    INSERT INTO p12_mudas.uso_muda_atividade
        (item_entrega_id, atividade_id, area_id, quantidade_utilizada, data_aplicacao, registrador_id)
    VALUES (2, 5, 1, 10, CURRENT_DATE, 3);
ROLLBACK;

-- ============================================================================
-- BLOCO 12 [ERRO ESPERADO]: BLOQUEIO P06 (REABRIR ATIVIDADE CONCLUIDA)
-- O que demonstrar: Tentativa de reabrir ATIV-2026-001 ja concluida.
-- Regra comprovada: RN-P06-05 (concluida ou cancelada nao reabre).
-- Resultado esperado: ERRO -> atividade ATIV-2026-001 em status "concluida" e definitiva.
-- ============================================================================
BEGIN;
    UPDATE core.atividade_manejo SET status = 'planejada' WHERE atividade_id = 1;
ROLLBACK;

-- ============================================================================
-- BLOCO 13: PARTICIPACAO SUSPENSA BLOQUEADA POR RLS PRESERVANDO AUTORIA (E02-P28)
-- O que demonstrar: Tiago (pessoa 10, status='suspensa') nao visualiza nenhuma
--                   atividade, mas sua autoria historica permanece em execucao_participante.
-- Regra comprovada: E02-P28 / TR-01 / TR-02.
-- Resultado esperado: 0 linhas para Tiago no RLS; 1 linha historica preservada na consulta admin.
-- ============================================================================
BEGIN;
    SET LOCAL ROLE silvipro_operador;
    SET LOCAL app.current_pessoa_id = '10';
    SET LOCAL app.current_organizacao_id = '1';
    SELECT COUNT(*) AS atividades_visiveis_por_tiago_suspenso FROM core.atividade_manejo;
ROLLBACK;

-- Consulta administrativa comprovando preservacao da autoria historica de Tiago
SELECT p.nome_completo, po.status AS status_participacao, ep.registro_execucao_id, ep.funcao_no_periodo
FROM p06_operacao.execucao_participante ep
JOIN core.participacao_organizacional po ON po.participacao_id = ep.participacao_id
JOIN core.pessoa p                       ON p.pessoa_id        = po.pessoa_id
WHERE p.pessoa_id = 10;

-- ============================================================================
-- BLOCO 14: CONTROLE DE VOLUMETRIA E ENCERRAMENTO
-- O que demonstrar: Base intacta apos toda a demonstracao pratica.
-- ============================================================================
SELECT 'core.atividade_manejo'                AS tabela, COUNT(*) AS registros FROM core.atividade_manejo
UNION ALL SELECT 'p06_operacao.registro_execucao',       COUNT(*) FROM p06_operacao.registro_execucao
UNION ALL SELECT 'p12_mudas.item_entrega',               COUNT(*) FROM p12_mudas.item_entrega
UNION ALL SELECT 'p14_veterinario.manifestacao_parecer', COUNT(*) FROM p14_veterinario.manifestacao_parecer
UNION ALL SELECT 'p16_solicitacoes.solicitacao_atendimento', COUNT(*) FROM p16_solicitacoes.solicitacao_atendimento;
