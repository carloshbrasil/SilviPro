-- ============================================================================
-- PROJETO ACADEMICO DE BANCO DE DADOS - SILVIPRO (P06, P12, P14 e P16)
-- Arquivo: sql/05_insercao_dados.sql
-- Objetivo: Povoamento da base de dados com registros 100% ficticios,
--           coerentes com as entrevistas simuladas (v0.9) e o Caderno (v1.17),
--           cobrindo os quatro modelos de negocio e cenarios de seguranca/RLS.
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. NUCLEO COMPARTILHADO (SCHEMA core)
-- ============================================================================

INSERT INTO core.organizacao (organizacao_id, codigo, nome, tipo, ativa) VALUES
(1, 'IAPS',       'Instituto de Apoio a Producao Silvipastoril',        'instituto',   TRUE),
(2, 'COOP-SILVI', 'Cooperativa Regional Silvipastoril do Cerrado',      'cooperativa', TRUE);

INSERT INTO core.unidade_produtiva (unidade_id, codigo, nome, localizacao_descricao, municipio, uf, finalidade) VALUES
(1, 'UP-01', 'Fazenda Boa Esperanca', 'Estrada Vicinal Km 14, Zona Rural',  'Vicosa',      'MG', 'Sistema silvipastoril leiteiro com eucalipto em renques'),
(2, 'UP-02', 'Sitio Vale Verde',      'Rodovia GO-210, Km 32, Corrego Sul', 'Rio Verde',   'GO', 'Integracao pecuaria de corte e arvores nativas dispersas'),
(3, 'UP-03', 'Estancia Serra Alta',   'Bacia do Rio Pardo, Gleba 04',       'Vitoria da Conquista', 'BA', 'Unidade parceira em recuperacao de pastagem arborizada');

INSERT INTO core.vinculo_acompanhamento (vinculo_id, organizacao_id, unidade_id, vinculo_anterior_id, status, data_inicio, data_fim, motivo_status) VALUES
(1, 1, 1, NULL, 'ativo',    '2026-03-01', NULL, 'Admissao concluida com caracterizacao minima e autorizacao de entrada (P01).'),
(2, 1, 2, NULL, 'ativo',    '2026-04-10', NULL, 'Admissao validada pela gestao do IAPS.'),
(3, 1, 3, NULL, 'suspenso', '2026-05-01', NULL, 'Pausa temporaria solicitada pelo produtor ate regularizacao de acesso (TR-01).'),
(4, 2, 3, NULL, 'ativo',    '2026-06-15', NULL, 'Vinculo independente com outra organizacao (E02-P23).');

-- Pessoas (personagens das entrevistas + usuarios adicionais ficticios)
INSERT INTO core.pessoa (pessoa_id, nome_completo, email, telefone, registro_profissional, natureza, ativa) VALUES
(1,  'Helena Duarte',          'helena.duarte@iaps.org.br',       '(31) 99100-0001', NULL,            'interna',              TRUE),
(2,  'Marcelo Costa',          'marcelo.costa@iaps.org.br',       '(31) 99100-0002', 'CREA-MG 44120', 'interna',              TRUE),
(3,  'Joao Batista Ferreira',  'joao.ferreira@iaps.org.br',       '(31) 99100-0003', NULL,            'interna',              TRUE),
(4,  'Eng. Camila Nunes',      'camila.nunes@iaps.org.br',        '(31) 99100-0004', 'CREA-MG 11223', 'interna',              TRUE),
(5,  'Rafael Souza',           'rafael.souza@boaesperanca.rural', '(31) 99200-0005', NULL,            'produtor',             TRUE),
(6,  'Marina Lopes',           'marina@viveiromatanativa.com.br', '(31) 99300-0006', NULL,            'fornecedor_externo',   TRUE),
(7,  'Dra. Livia Moreira',     'livia.moreira@vetcampo.med.br',   '(31) 99400-0007', 'CRMV-MG 9876',  'especialista_externa', TRUE),
(8,  'Lucas Andrade',          'lucas.andrade@iaps.org.br',       '(31) 99100-0008', NULL,            'interna',              TRUE),
(9,  'Clara Mendes',           'clara.mendes@valeverde.rural',    '(64) 99500-0009', NULL,            'produtor',             TRUE),
(10, 'Tiago Pereira',          'tiago.pereira@iaps.org.br',       '(31) 99100-0010', NULL,            'interna',              TRUE);

-- Participacoes organizacionais (Nota: Marina [6] e Dra. Livia [7] NAO possuem participacao/login no sistema - DD-G03)
INSERT INTO core.participacao_organizacional
    (participacao_id, pessoa_id, organizacao_id, papel_negocio, status, data_inicio, data_fim, motivo_alteracao, autorizado_por_pessoa_id) VALUES
(1, 1,  1, 'gestor',               'ativa',    '2026-01-10', NULL, 'Gestora titular do programa IAPS.',                          1),
(2, 2,  1, 'tecnico',              'ativa',    '2026-01-15', NULL, 'Tecnico extensionista designado.',                           1),
(3, 3,  1, 'operador_campo',       'ativa',    '2026-02-01', NULL, 'Operador de campo atribuido a UP-01.',                       1),
(4, 4,  1, 'responsavel_tecnica',  'ativa',    '2026-01-10', NULL, 'Responsavel tecnica habilitada (CREA-MG 11223).',            1),
(5, 5,  1, 'produtor',             'ativa',    '2026-03-01', NULL, 'Produtor titular da Fazenda Boa Esperanca (UP-01).',         1),
(6, 8,  1, 'admin_organizacional', 'ativa',    '2026-01-10', NULL, 'Apoio administrativo para gestao de acessos IAPS.',          1),
(7, 9,  1, 'produtor',             'ativa',    '2026-04-10', NULL, 'Produtora titular do Sitio Vale Verde (UP-02).',             1),
(8, 10, 1, 'operador_campo',       'suspensa', '2026-02-01', NULL, 'Afastamento temporario: acesso revogado imediatamente (E02-P28).', 1);

-- Escopo de unidades autorizadas por participacao (base para RLS - E02-P15, E03-P09, DN-G04)
INSERT INTO core.participacao_unidade
    (participacao_unidade_id, participacao_id, unidade_id, representante_produtor, data_inicio, data_fim, fundamento) VALUES
-- Helena (gestor): UP-01, UP-02, UP-03
(1,  1, 1, FALSE, '2026-03-01', NULL, 'Gestao do programa IAPS'),
(2,  1, 2, FALSE, '2026-04-10', NULL, 'Gestao do programa IAPS'),
(3,  1, 3, FALSE, '2026-05-01', NULL, 'Gestao do programa IAPS'),
-- Marcelo (tecnico): UP-01 e UP-02
(4,  2, 1, FALSE, '2026-03-01', NULL, 'Designacao tecnica UP-01'),
(5,  2, 2, FALSE, '2026-04-10', NULL, 'Designacao tecnica UP-02'),
-- Joao (operador): APENAS UP-01 (para provar isolamento de unidade E03-P09)
(6,  3, 1, FALSE, '2026-03-01', NULL, 'Designacao operacional exclusiva UP-01'),
-- Camila (responsavel_tecnica): UP-01, UP-02, UP-03
(7,  4, 1, FALSE, '2026-03-01', NULL, 'Responsabilidade tecnica IAPS'),
(8,  4, 2, FALSE, '2026-04-10', NULL, 'Responsabilidade tecnica IAPS'),
(9,  4, 3, FALSE, '2026-05-01', NULL, 'Responsabilidade tecnica IAPS'),
-- Rafael (produtor): APENAS UP-01 (representante vigente DN-G04)
(10, 5, 1, TRUE,  '2026-03-01', NULL, 'Proprietario representante da UP-01'),
-- Clara (produtor): APENAS UP-02 (representante vigente DN-G04)
(11, 7, 2, TRUE,  '2026-04-10', NULL, 'Proprietaria representante da UP-02'),
-- Tiago (participacao suspensa): historico em UP-01
(12, 8, 1, FALSE, '2026-03-01', NULL, 'Atuacao anterior a suspensao');

-- Areas de manejo
INSERT INTO core.area_manejo (area_id, unidade_id, codigo, nome, tipo_area, area_hectares, origem_medida_area) VALUES
(1, 1, 'T1-EUC',   'Talhao 1 - Renques de Eucalipto', 'talhao',  12.50, 'medida'),
(2, 1, 'PIQ-02',   'Piquete 02 - Brachiaria Sombreada','piquete', 8.20, 'medida'),
(3, 1, 'RENQ-02',  'Renque Leste 02',                 'renque',   4.10, 'calculada'),
(4, 2, 'PIQ-VV01', 'Piquete Principal Vale Verde',    'piquete', 15.00, 'informada'),
(5, 3, 'GLB-SA01', 'Gleba Norte Serra Alta',          'talhao',  10.00, 'informada');

-- Lotes animais
INSERT INTO core.lote_animal (lote_animal_id, organizacao_id, unidade_id, area_atual_id, codigo_lote, categoria, efetivo_atual, ativo) VALUES
(1, 1, 1, 2, 'LOTE-B01', 'Vacas em lactacao Girolando', 28, TRUE),
(2, 1, 1, 1, 'LOTE-B02', 'Novilhas de recria',          19, TRUE),
(3, 1, 2, 4, 'LOTE-C01', 'Bovinos de corte Nelore',     45, TRUE);

-- Versoes de orientacao tecnica (P04)
INSERT INTO core.versao_orientacao
    (versao_orientacao_id, organizacao_id, unidade_id, area_id, codigo_orientacao, numero_versao, versao_anterior_id, status, resumo_tecnico, autor_participacao_id, validador_participacao_id, data_decisao, motivo_decisao) VALUES
(1, 1, 1, 1, 'ORI-UP01-001', 1, NULL, 'validada', 'Implantacao de 500 mudas de Eucalyptus urograndis em renques duplos espacamento 3x2m no Talhao 1.', 2, 4, '2026-09-20 14:00:00-03', 'Validada pela RT Camila Nunes conforme protocolo regional.'),
(2, 1, 1, 3, 'ORI-UP01-002', 1, NULL, 'retirada', 'Poda de conducao ate 40% da copa no Renque Leste 02.', 2, 4, '2026-10-22 10:30:00-03', 'Retirada por nova evidencia de estresse hidrico na area (Cenario 14.3.7).'),
(3, 1, 1, 2, 'ORI-UP01-003', 1, NULL, 'validada', 'Manejo rotacionado do Lote B01 entre Piquete 02 e area de sombra.', 2, 4, '2026-10-05 09:00:00-03', 'Validada considerando sombreamento e acesso a agua.'),
(4, 1, 2, 4, 'ORI-UP02-001', 1, NULL, 'validada', 'Adubacao de manutencao da pastagem no Piquete Principal Vale Verde.', 2, 4, '2026-10-12 11:00:00-03', 'Validada para condicoes do Cerrado GO.');

-- Atividades de manejo (OBJ-06)
INSERT INTO core.atividade_manejo
    (atividade_id, organizacao_id, unidade_id, area_id, lote_animal_id, versao_orientacao_id, atividade_antecedente_id,
     codigo, descricao, tipo_atividade, quantidade_prevista, unidade_medida, prazo_previsto, criterio_conclusao,
     responsavel_principal_id, status, concluida_em) VALUES
(1, 1, 1, 1, NULL, 1, NULL, 'ATIV-2026-001', 'Implantacao inicial de mudas de eucalipto nos renques do Talhao 1', 'implantacao_mudas', 300.00, 'mudas', '2026-10-18', 'Alinhamento dos renques conferido, covas adubadas e 300 mudas implantadas com registro fotografico.', 3, 'concluida', '2026-10-17 16:30:00-03'),
(2, 1, 1, 3, NULL, 2, NULL, 'ATIV-2026-002', 'Poda de conducao das arvores jovens do Renque Leste 02', 'manejo_arboreo', 80.00, 'arvores', '2026-10-25', 'Poda limpa sem lascamento e residuos alinhados na entrelinha.', 3, 'aguardando_conferencia', NULL),
(3, 1, 1, 2, 1,    3, NULL, 'ATIV-2026-003', 'Movimentacao do Lote B01 para novo piquete rotacionado', 'movimentacao_lote', 28.00, 'animais', '2026-10-24', 'Lote transferido com acesso verificado a agua e sombra sem estresse.', 3, 'suspensa', NULL),
(4, 1, 1, 2, 1,    3, NULL, 'ATIV-2026-004', 'Remanejo programado do Lote B01 (bloqueado por restricao veterinaria vigente)', 'movimentacao_lote', 28.00, 'animais', '2026-11-15', 'Verificacao tecnica, operacional e ausencia de restricao veterinaria vigente.', 3, 'planejada', NULL),
(5, 1, 1, 1, NULL, 1, 1,    'ATIV-2026-005', 'Implantacao complementar de mudas de eucalipto no Talhao 1 (faixa sul)', 'implantacao_mudas', 150.00, 'mudas', '2026-11-20', 'Plantio conforme espacamento 3x2m com mudas conferidas disponiveis.', 3, 'liberada', NULL),
(6, 1, 2, 4, NULL, 4, NULL, 'ATIV-2026-006', 'Avaliacao e manejo de forragem no Sitio Vale Verde (UP-02)', 'manejo_pastagem', 15.00, 'hectares', '2026-11-25', 'Registro de altura de pasto e oferta de forragem conferido.', 2, 'planejada', NULL);

-- Ocorrencias de campo (P07 - ciclo independente TR-04)
INSERT INTO core.ocorrencia_campo
    (ocorrencia_id, organizacao_id, unidade_id, area_id, codigo, origem_processo, descricao, gravidade, status,
     relator_pessoa_id, registrador_participacao_id, responsavel_analise_id, data_fato) VALUES
(1, 1, 1, 2, 'OCOR-2026-001', 'P06', 'Risco ao bem-estar animal: duas vacas do Lote B01 apresentaram claudicacao e estresse termico durante tentativa de movimentacao; trabalho interrompido imediatamente.', 'alta',  'em_analise', 3, 3, 2, '2026-10-20 08:40:00-03'),
(2, 1, 1, 1, 'OCOR-2026-002', 'P12', 'Divergencia no recebimento ENT-2026-001: lote de mudas nativas entregue com identificacao divergente da especie prevista e raizes enoveladas.', 'media', 'em_tratamento', 3, 2, 2, '2026-10-10 11:15:00-03'),
(3, 1, 1, 2, 'OCOR-2026-003', 'P16', 'Rebaixamento irregular de pastagem sob copa densa no Piquete 02 relatado pelo produtor Rafael.', 'media', 'registrada', 5, 2, 2, '2026-10-26 15:00:00-03');

-- Visitas tecnicas (P03 - ciclo independente TR-04)
INSERT INTO core.visita_tecnica
    (visita_id, organizacao_id, unidade_id, codigo, motivo, status, data_prevista, tecnico_responsavel_id) VALUES
(1, 1, 1, 'VIS-2026-001', 'Visita tecnica originada pelo encaminhamento da solicitacao SOL-2026-001 para avaliar pastagem no Piquete 02.', 'agendada', '2026-11-05', 2);

-- Documentos e evidencias (DN-G06, DN-G09)
INSERT INTO core.documento_evidencia
    (evidencia_id, organizacao_id, unidade_id, natureza, titulo, descricao_conteudo, referencia_arquivo_uri, data_fato, origem_informacao, autor_pessoa_id, registrador_participacao_id) VALUES
(1, 1, 1, 'fotografia',          'Foto renques Talhao 1 apos retrabalho', 'Registro fotografico do alinhamento corrigido e coroamento das mudas no Talhao 1.', 'storage://silvipro/up01/ativ001_foto_retrabalho.jpg', '2026-10-16 15:20:00-03', 'Operador em campo', 3, 3),
(2, 1, 1, 'medicao',             'Medicao de espacamento Talhao 1',       'Amostragem de 20 pontos confirmando espacamento 3,0m x 2,0m.',                        'storage://silvipro/up01/ativ001_medicao.pdf',         '2026-10-16 16:00:00-03', 'Operador em campo', 3, 3),
(3, 1, 1, 'relato_identificado', 'Relato de claudicacao Lote B01',        'Relato imediato de Joao sem fotografia devido a prioridade de protecao animal.',       NULL,                                                  '2026-10-20 08:40:00-03', 'Relato direto de campo', 3, 3),
(4, 1, 1, 'documento_externo',   'Parecer Veterinario PV-2026-001',       'Resumo incorporado do parecer emitido por Dra. Livia Moreira (CRMV-MG 9876).',         'storage://silvipro/up01/parecer_vet_001_v2.pdf',      '2026-10-21 17:00:00-03', 'Especialista veterinaria externa', 7, 2),
(5, 1, 1, 'fotografia',          'Foto pastagem Piquete 02 - Rafael',     'Imagem enviada pelo produtor mostrando falhas de cobertura sob sombra.',               'storage://silvipro/up01/sol001_piquete02.jpg',        '2026-10-25 10:15:00-03', 'Produtor proprietario', 5, 5);

-- ============================================================================
-- 2. MODELO P06 - EXECUTAR E CONFERIR OPERACAO DE CAMPO (SCHEMA p06_operacao)
-- ============================================================================

-- Liberacoes historicas (temporariamente desabilita apenas o trigger de usuario para carga de atividades ja concluidas/suspensas)
ALTER TABLE p06_operacao.liberacao_atividade DISABLE TRIGGER trg_validar_liberacao_atividade;

INSERT INTO p06_operacao.liberacao_atividade
    (liberacao_id, atividade_id, versao_orientacao_id, numero_liberacao, confirmacao_tecnica_ok, tecnico_verificador_id,
     data_confirmacao_tecnica, confirmacao_operacional_ok, gestor_liberador_id, data_liberacao, observacoes, vigente) VALUES
(1, 1, 1, 1, TRUE, 2, '2026-10-11 08:00:00-03', TRUE, 1, '2026-10-11 09:00:00-03', 'Primeira liberacao de plantio no Talhao 1.', FALSE),
(2, 1, 1, 2, TRUE, 2, '2026-10-15 08:30:00-03', TRUE, 1, '2026-10-15 09:15:00-03', 'Nova liberacao apos devolucao por retrabalho fisico de alinhamento.', TRUE),
(3, 2, 2, 1, TRUE, 2, '2026-10-18 08:00:00-03', TRUE, 1, '2026-10-18 09:00:00-03', 'Liberacao emitida quando ORI-UP01-002 ainda estava validada.', TRUE),
(4, 3, 3, 1, TRUE, 2, '2026-10-19 14:00:00-03', TRUE, 1, '2026-10-19 15:00:00-03', 'Liberacao anterior a ocorrencia de risco animal.', FALSE),
(5, 5, 1, 1, TRUE, 2, '2026-11-01 08:00:00-03', TRUE, 1, '2026-11-01 09:00:00-03', 'Liberacao vigente para implantacao complementar na faixa sul.', TRUE);

ALTER TABLE p06_operacao.liberacao_atividade ENABLE TRIGGER trg_validar_liberacao_atividade;

-- Desabilitar temporariamente trigger de status em registro_execucao APENAS para carga historica de atividades ja concluidas/suspensas
-- (os dados historicos obedecem integralmente as regras, pois ocorreram quando as atividades estavam liberadas/em_execucao)
ALTER TABLE p06_operacao.registro_execucao DISABLE TRIGGER trg_validar_registro_execucao;

INSERT INTO p06_operacao.registro_execucao
    (registro_execucao_id, atividade_id, liberacao_id, versao_orientacao_usada_id, tipo_execucao, motivo_retrabalho,
     inicio_real, fim_real, termino_informado, data_termino_informado, descricao_realizado, quantidade_realizada,
     unidade_medida, executor_principal_id, registrador_id, informante_pessoa_id) VALUES
-- Passagem 1 da ATIV-01 (servico novo, devolvida para retrabalho) - com autoria historica preservada de Tiago (suspenso) e Joao
(1, 1, 1, 1, 'servico_novo', NULL, '2026-10-12 07:30:00-03', '2026-10-13 16:00:00-03', TRUE, '2026-10-13 16:30:00-03',
 'Plantio inicial de 300 mudas nos renques do Talhao 1.', 300.00, 'mudas', 3, 3, NULL),
-- Passagem 2 da ATIV-01 (retrabalho fisico - DN-P06-07: nao soma como producao nova!)
(2, 1, 2, 1, 'retrabalho', 'Realinhamento de 45 covas fora do espacamento 3x2m e coroamento complementar.',
 '2026-10-16 07:30:00-03', '2026-10-16 15:30:00-03', TRUE, '2026-10-16 16:00:00-03',
 'Replantio e realinhamento de 45 mudas nos renques corrigidos.', 45.00, 'mudas', 3, 3, NULL),
-- Passagem da ATIV-02 (termino informado antes da retirada da orientacao ORI-UP01-002 - Cenario 14.3.7)
(3, 2, 3, 2, 'servico_novo', NULL, '2026-10-19 07:30:00-03', '2026-10-21 15:00:00-03', TRUE, '2026-10-21 15:30:00-03',
 'Poda de conducao executada em 80 arvores do Renque Leste 02 conforme versao vigente no inicio.', 80.00, 'arvores', 3, 3, NULL),
-- Passagem interrompida da ATIV-03 (suspensao por risco animal)
(4, 3, 4, 3, 'servico_novo', NULL, '2026-10-20 07:45:00-03', '2026-10-20 08:35:00-03', FALSE, NULL,
 'Iniciada conducao do Lote B01; interrompida apos 10 animais deslocados por sinal de claudicacao.', 10.00, 'animais', 3, 3, NULL);

ALTER TABLE p06_operacao.registro_execucao ENABLE TRIGGER trg_validar_registro_execucao;

-- Participantes efetivos de cada periodo (DN-P06-01 - preserva autoria de Tiago [participacao 8] mesmo apos suspensao)
INSERT INTO p06_operacao.execucao_participante (registro_execucao_id, participacao_id, funcao_no_periodo) VALUES
(1, 3, 'Operador principal de plantio'),
(1, 8, 'Auxiliar de coveamento e alinhamento'),
(2, 3, 'Operador responsavel pelo retrabalho'),
(3, 3, 'Operador de poda'),
(4, 3, 'Operador de manejo animal');

-- Evidencias vinculadas a execucao
INSERT INTO p06_operacao.evidencia_execucao (registro_execucao_id, evidencia_id, finalidade) VALUES
(2, 1, 'Comprovacao visual do realinhamento e coroamento apos retrabalho'),
(2, 2, 'Medicao amostral do espacamento 3x2m exigida pelo criterio de conclusao'),
(4, 3, 'Relato imediato de impedimento e protecao animal na suspensao');

-- Suspensao de atividade (RN-P06-04, DN-P06-03)
INSERT INTO p06_operacao.suspensao_atividade
    (suspensao_id, atividade_id, registro_execucao_id, ocorrencia_id, momento_suspensao, motivo, realizado_parcial, envolve_risco, autor_participacao_id, justificativa_sem_ocorrencia) VALUES
(1, 3, 4, 1, '2026-10-20 08:35:00-03', 'Risco ao bem-estar animal: sinais de claudicacao e estresse termico no Lote B01.',
 '10 animais retornados em seguranca a area sombreada com agua disponivel.', TRUE, 3, NULL);

-- Conferencias de execucao (historico: 1 devolucao por retrabalho + 1 conclusao favoravel na ATIV-01)
INSERT INTO p06_operacao.conferencia_execucao
    (conferencia_id, atividade_id, registro_execucao_id, conferente_id, data_conferencia, criterio_aplicado, resultado, fundamento_decisao, parecer_rt_participacao_id, parecer_rt_texto) VALUES
(1, 1, 1, 2, '2026-10-14 10:00:00-03', 'Alinhamento 3x2m e coroamento completo no Talhao 1.', 'devolvida_retrabalho',
 'Constatadas 45 covas desalinhadas no setor leste do Talhao 1; exigido retrabalho fisico antes da conclusao.', NULL, NULL),
(2, 1, 2, 2, '2026-10-17 16:30:00-03', 'Alinhamento 3x2m, coroamento e evidencias fotografica e metrica.', 'concluida',
 'Retrabalho conferido em campo com medicao amostral e fotografias coerentes; criterio operacional atendido.', NULL, NULL);

-- Avaliacao agronomica posterior (RN-P06-06, DN-P06-09: efeito agronomico separado da conclusao operacional)
INSERT INTO p06_operacao.avaliacao_agronomica_posterior
    (avaliacao_agronomica_id, organizacao_id, unidade_id, area_id, data_avaliacao, metodo_avaliacao, resultado_observado, efeito_classificacao, responsavel_id) VALUES
(1, 1, 1, 1, '2026-11-10', 'Contagem de sobrevivencia aos 25 dias pos-plantio (amostragem censitaria)', 'Taxa de pegamento de 96,7% (290 de 300 mudas vigorosas), sem sinais de ataque de formigas.', 'favoravel', 2);

INSERT INTO p06_operacao.avaliacao_agronomica_atividade (avaliacao_agronomica_id, atividade_id) VALUES
(1, 1);

-- ============================================================================
-- 3. MODELO P12 - RECEBER E CONFERIR MUDAS FLORESTAIS (SCHEMA p12_mudas)
-- ============================================================================

INSERT INTO p12_mudas.fornecedor (fornecedor_id, organizacao_id, nome_viveiro, contato_pessoa_id, municipio, uf, ativo) VALUES
(1, 1, 'Viveiro Mata Nativa Ltda', 6, 'Ponte Nova', 'MG', TRUE);

INSERT INTO p12_mudas.lote_mudas (lote_mudas_id, fornecedor_id, codigo_lote_fornecedor, especie_declarada, procedencia_declarada, observacao_origem) VALUES
(1, 1, 'VMN-EUC-2026-01', 'Eucalyptus urograndis (Clone I144)', 'Matriz clonal certificada Viveiro Mata Nativa - Lote Outono/2026', 'Declaracao recebida via documento externo enviado por Marina Lopes.'),
(2, 1, 'VMN-NAT-2026-07', 'Handroanthus impetiginosus (Ipe-roxo)', 'Coleta de matrizes regionais Zona da Mata MG', 'Lote sujeito a conferencia de especie na chegada.');

INSERT INTO p12_mudas.registro_origem
    (registro_origem_id, organizacao_id, lote_mudas_id, tipo_documento, codigo_documento, emissor, data_emissao, referencia_conteudo, informante_pessoa_id, registrador_id) VALUES
(1, 1, 1, 'Termo de Procedencia de Mudas', 'TPM-2026-0891', 'Viveiro Mata Nativa Ltda', '2026-10-08', 'storage://silvipro/p12/tpm_2026_0891.pdf', 6, 2),
(2, 1, 2, 'Declaracao de Lote do Viveiro', 'DLV-2026-0144', 'Viveiro Mata Nativa Ltda', '2026-10-09', 'storage://silvipro/p12/dlv_2026_0144.pdf', 6, 2);

-- Duas entregas em dias distintos (DN-P12-03: entregas parciais do mesmo lote preservam identidade propria)
INSERT INTO p12_mudas.entrega_mudas
    (entrega_id, organizacao_id, unidade_id, fornecedor_id, codigo_entrega, data_chegada, recebedor_id, observacoes_chegada) VALUES
(1, 1, 1, 1, 'ENT-2026-001', '2026-10-10', 3, 'Chegada de mudas de eucalipto e lote de nativas na Fazenda Boa Esperanca.'),
(2, 1, 1, 1, 'ENT-2026-002', '2026-10-18', 3, 'Segunda entrega parcial do lote VMN-EUC-2026-01 e proposta de especie substituta.');

-- Itens de entrega (RN-P12-01: quantidade_declarada separada de quantidade_conferida_disponivel)
INSERT INTO p12_mudas.item_entrega
    (item_entrega_id, entrega_id, lote_mudas_id, especie_declarada, quantidade_declarada, quantidade_conferida_disponivel,
     condicao_observada, lacunas_identificadas, situacao_conferencia) VALUES
-- Item 1: conforme (500 declaradas, 480 conferidas aptas; 20 descartadas por dano de transporte)
(1, 1, 1, 'Eucalyptus urograndis (Clone I144)', 500, 480, 'Mudas rustificadas com altura media 28cm; 20 unidades avariadas no transporte.', NULL, 'conforme'),
-- Item 2: divergente (bloqueado para uso ate decisao tecnica - RN-P12-02)
(2, 1, 2, 'Handroanthus impetiginosus (Ipe-roxo)', 100, 0, 'Especie entregue aparenta divergencia morfologica e sistema radicular enovelado.', 'Aguardando esclarecimento de origem e parecer tecnico.', 'divergente'),
-- Item 3: entrega parcial do mesmo lote em dia diferente (DN-P12-03)
(3, 2, 1, 'Eucalyptus urograndis (Clone I144)', 200, 200, 'Mudas em excelente estado sanitario e substrato integro.', NULL, 'conforme'),
-- Item 4: proposta de substituicao aguardando decisao da RT Camila (RN-P12-04)
(4, 2, NULL, 'Corymbia citriodora (proposta substituta)', 120, NULL, 'Material disponibilizado pela fornecedora como alternativa sem aprovacao previa.', 'Sem documento de lote confirmado; aguarda avaliacao da RT.', 'pendente');

INSERT INTO p12_mudas.item_entrega_documento (item_entrega_id, registro_origem_id) VALUES
(1, 1),
(2, 2),
(3, 1);

-- Conferencias de recebimento (R090, R091, R092, RN-P12-01..04)
INSERT INTO p12_mudas.conferencia_recebimento
    (conferencia_recebimento_id, entrega_id, item_entrega_id, conferente_id, data_conferencia, documentacao_suficiente,
     resultado, descricao_divergencia, esclarecimento_fornecedor, ocorrencia_id, proposta_substituicao, decisao_rt_substituicao, rt_participacao_id, parecer_rt) VALUES
(1, 1, 1, 2, '2026-10-10 11:00:00-03', TRUE,  'conforme',   NULL, NULL, NULL, FALSE, NULL, NULL, NULL),
(2, 1, 2, 2, '2026-10-10 11:15:00-03', FALSE, 'divergente', 'Divergencia de identificacao botanica e raizes enoveladas em 100% das bandejas.', 'Marina Lopes informou por e-mail que revisara o registro do canteiro (nao encerra ocorrencia - RN-P12-03).', 2, FALSE, NULL, NULL, NULL),
(3, 2, 3, 2, '2026-10-18 10:00:00-03', TRUE,  'conforme',   NULL, NULL, NULL, FALSE, NULL, NULL, NULL),
(4, 2, 4, 2, '2026-10-18 10:30:00-03', FALSE, 'bloqueado',  'Fornecedora propos Corymbia citriodora no lugar da especie prescrita.', 'Marina ofereceu entrega imediata com menor custo.', NULL, TRUE, 'pendente', NULL, NULL);

-- Uso efetivo de mudas na ATIV-01 (300 de 480 conferidas -> saldo conferido disponivel = 180)
INSERT INTO p12_mudas.uso_muda_atividade
    (uso_muda_id, item_entrega_id, atividade_id, registro_execucao_id, area_id, quantidade_utilizada, unidade_medida, data_aplicacao, registrador_id) VALUES
(1, 1, 1, 1, 1, 300, 'mudas', '2026-10-12', 3);

-- ============================================================================
-- 4. MODELO P14 - PARECER VETERINARIO (SCHEMA p14_veterinario)
-- ============================================================================

INSERT INTO p14_veterinario.solicitacao_parecer
    (solicitacao_parecer_id, organizacao_id, unidade_id, codigo, solicitante_id, contexto_questao,
     informacao_requerida, periodo_interesse_inicio, periodo_interesse_fim, canal_externo_contato, status) VALUES
(1, 1, 1, 'SOL-VET-2026-001', 2,
 'Durante a tentativa de movimentacao do Lote B01 (ATIV-2026-003), duas vacas apresentaram claudicacao e estresse termico.',
 'Avaliacao sobre restricoes de deslocamento e condicoes de bem-estar necessarias para manejo futuro do Lote B01.',
 '2026-10-20', '2026-11-30', 'E-mail institucional e telefone direto com Dra. Livia Moreira (fora do SilviPro)', 'respondida');

INSERT INTO p14_veterinario.solicitacao_parecer_alvo (alvo_id, solicitacao_parecer_id, lote_animal_id, ocorrencia_id) VALUES
(1, 1, 1, 1);

-- Parecer com autora profissional externa (Dra. Livia [pessoa 7]) separada do registrador interno (Marcelo [participacao 2])
INSERT INTO p14_veterinario.parecer_veterinario
    (parecer_id, organizacao_id, unidade_id, codigo, autora_profissional_id, escopo_analise, referencia_documento_externo) VALUES
(1, 1, 1, 'PV-2026-001', 7,
 'Avaliacao de condicao locomotora e conforto termico do Lote B01 na Fazenda Boa Esperanca (sem prontuario clinico completo).',
 'Oficio Tecnico CRMV-MG-9876/2026-042');

-- Duas manifestacoes encadeadas (RN-P14-03: retificacao preserva a emissao 1 sem sobrescreve-la!)
INSERT INTO p14_veterinario.manifestacao_parecer
    (manifestacao_id, parecer_id, numero_emissao, manifestacao_anterior_id, data_emissao_profissional,
     registrador_id, conclusao, limites_parecer, trecho_fundamento, motivo_retificacao, vigente) VALUES
(1, 1, 1, NULL, '2026-10-20', 2,
 'Recomenda-se manter o Lote B01 sem deslocamentos longos por 15 dias em piquete sombreado com agua ad libitum.',
 'Valido exclusivamente para o Lote B01; nao substitui avaliacao de pastagem nem validacao integrada.',
 'Inspecao preliminar baseada no relato de campo OCOR-2026-001.', NULL, FALSE),
(2, 1, 2, 1, '2026-10-21', 2,
 'Retificacao apos visita clinica externa: manter restricao de movimentacao do Lote B01 ate reavaliacao profissional expressa.',
 'Aplicavel apenas ao Lote B01; nao abrange Lote B02 nem libera atividades operacionais automaticamente.',
 'Avaliacao presencial dos cascos e indice de estresse termico em 21/10/2026.',
 'Nova evidencia presencial constatou necessidade de condicionar liberacao a reavaliacao veterinaria, nao apenas prazo fixo.', TRUE);

INSERT INTO p14_veterinario.parecer_solicitacao_vinculo (parecer_id, solicitacao_parecer_id) VALUES
(1, 1);

-- Restricoes veterinarias: 1 vigente (bloqueando ATIV-04 sobre Lote B01!) e 1 cessada formalmente
INSERT INTO p14_veterinario.restricao_veterinaria
    (restricao_id, manifestacao_id, lote_animal_id, descricao_restricao, data_inicio_vigencia, data_fim_prevista,
     condicao_cessacao, status, data_cessacao, fundamento_cessacao, confirmado_por_profissional_id, registrador_cessacao_id) VALUES
(1, 2, 1, 'Proibida movimentacao de longa distancia ou troca de piquete do Lote B01 ate nova reavaliacao veterinaria.',
 '2026-10-21', NULL, 'Confirmacao expressa da Dra. Livia Moreira apos recuperacao locomotora dos animais.', 'vigente', NULL, NULL, NULL, NULL),
(2, 1, 2, 'Restricao preventiva de acesso ao corredor umido para o Lote B02 por 5 dias.',
 '2026-10-12', '2026-10-17', 'Secagem do corredor e confirmacao veterinaria.', 'cessada', '2026-10-18',
 'Corredor drenado e inspecionado sem risco podal conforme confirmacao da Dra. Livia.', 7, 2);

-- Incorporacao do parecer a orientacao integrada e a atividade (RN-P14-04)
INSERT INTO p14_veterinario.incorporacao_parecer
    (incorporacao_id, manifestacao_id, versao_orientacao_id, atividade_id, incorporado_por_id, fundamento_uso) VALUES
(1, 2, 3, 3, 2, 'Incorporado ao acompanhamento da ATIV-2026-003 e submetido a ciencia da RT Camila para revisao de manejo integrado.');

-- ============================================================================
-- 5. MODELO P16 - SOLICITACOES DE ATENDIMENTO (SCHEMA p16_solicitacoes)
-- ============================================================================

INSERT INTO p16_solicitacoes.solicitacao_atendimento
    (solicitacao_id, organizacao_id, unidade_id, area_id, codigo, solicitante_pessoa_id, contato_solicitante,
     motivo, urgencia_percebida, prioridade_atribuida, status, solicitacao_referencia_id, motivo_encerramento, data_solicitacao) VALUES
-- SOL-01: aceita e encaminhada para visita (VIS-01) e ocorrencia (OCOR-03)
(1, 1, 1, 2, 'SOL-2026-001', 5, '(31) 99200-0005 / rafael.souza@boaesperanca.rural',
 'Queda visivel na oferta de forragem sob as copas do Piquete 02 nas ultimas tres semanas.',
 'alta', 'alta', 'encaminhada', NULL, NULL, '2026-10-25 10:10:00-03'),
-- SOL-02: duplicada apontando para SOL-01 (RN-P16-05)
(2, 1, 1, 2, 'SOL-2026-002', 5, '(31) 99200-0005',
 'Reforco de pedido sobre o mesmo problema de sombreamento e pasto ralo no Piquete 02.',
 'urgente', NULL, 'duplicada', 1, 'Confirmada duplicidade sobre a mesma area e episodio acompanhado em SOL-2026-001.', '2026-10-26 08:20:00-03'),
-- SOL-03: incompleta aguardando complemento + providencia protetiva urgente (RN-P16-02, RN-P16-06)
(3, 1, 1, 1, 'SOL-2026-003', 5, '(31) 99200-0005',
 'Cerca danificada proxima as mudas recem-implantadas com risco de entrada de gado.',
 'urgente', NULL, 'aguardando_complemento', NULL, NULL, '2026-10-27 07:15:00-03'),
-- SOL-04: unidade alheia UP-02 (Clara Mendes) para testar isolamento RLS contra Rafael (E02-P15)
(4, 1, 2, 4, 'SOL-2026-004', 9, '(64) 99500-0009',
 'Solicitacao de orientacao para adubacao de cobertura no Piquete Principal Vale Verde.',
 'media', NULL, 'recebida', NULL, NULL, '2026-10-28 09:00:00-03'),
-- SOL-05: recusada com motivo (fora do escopo - RN-P16-04, TR-07)
(5, 1, 1, NULL, 'SOL-2026-005', 5, '(31) 99200-0005',
 'Pedido de intermediacao comercial e emissao de nota fiscal de venda de animais.',
 'baixa', NULL, 'recusada', NULL, 'Fora do escopo institucional do SilviPro: vendas, notas fiscais e intermediacao comercial nao integram o programa (E02-P06, TR-07).', '2026-10-24 14:00:00-03');

-- Complementos de solicitacao (RN-P16-02)
INSERT INTO p16_solicitacoes.complemento_solicitacao
    (complemento_id, solicitacao_id, tipo, autor_pessoa_id, registrador_id, conteudo, evidencia_id) VALUES
(1, 1, 'resposta', 5, 5, 'Segue fotografia da area mais afetada sob as arvores do Piquete 02.', 5),
(2, 3, 'pedido',   2, 2, 'Favor informar a extensao aproximada da cerca rompida e se alguma muda ja foi pisoteada.', NULL);

-- Triagens tecnicas (R116, R117)
INSERT INTO p16_solicitacoes.triagem_atendimento
    (triagem_id, solicitacao_id, tecnico_responsavel_id, vigente, analise_preliminar, lacunas_identificadas, indicacao_duplicidade_id, parecer_rt_participacao_id, parecer_rt_texto) VALUES
(1, 1, 2, TRUE, 'Demanda pertinente ao acompanhamento silvipastoril; requer visita tecnica de avaliacao de luz e forragem e registro de ocorrencia.', NULL, NULL, 4, 'Avaliar necessidade de desrama ou ajuste de lotacao apos medicao em visita.'),
(2, 2, 2, TRUE, 'Verificada identidade de unidade, Piquete 02 e episodio em andamento na SOL-2026-001; recomenda-se classificar como duplicada.', NULL, 1, NULL, NULL),
(3, 3, 2, TRUE, 'Risco imediato contido por protecao provisoria; faltam detalhes da extensao do dano para definir encaminhamento definitivo.', 'Extensao em metros e contagem de mudas afetadas.', NULL, NULL, NULL);

-- Decisoes institucionais da Gestora Helena (R118, R119)
INSERT INTO p16_solicitacoes.decisao_atendimento
    (decisao_id, solicitacao_id, gestor_decisor_id, tipo_decisao, prioridade_atribuida, vinculo_verificado_id, justificativa) VALUES
(1, 1, 1, 'aceita_encaminhamento', 'alta', 1, 'Vinculo ativo confirmado e disponibilidade de equipe tecnica para visita na primeira semana de novembro.'),
(2, 2, 1, 'duplicada',             NULL,   1, 'Duplicidade confirmada com base na triagem tecnica; acompanhamento mantido na SOL-2026-001.'),
(3, 5, 1, 'recusada',              NULL,   1, 'Demanda de natureza comercial/fiscal fora da fronteira de atuacao do IAPS.');

-- Encaminhamentos da SOL-01 (RN-P16-03, DN-P16-02: 1 solicitacao -> 2 encaminhamentos independentes)
INSERT INTO p16_solicitacoes.encaminhamento_atendimento
    (encaminhamento_id, decisao_id, solicitacao_id, tipo_destino, descricao, responsavel_principal_id, visita_id, ocorrencia_id, atividade_id, versao_orientacao_id) VALUES
(1, 1, 1, 'visita_tecnica',   'Agendar visita tecnica VIS-2026-001 para medicao de sombreamento e forragem no Piquete 02.', 2, 1, NULL, NULL, NULL),
(2, 1, 1, 'ocorrencia_campo', 'Acompanhar ocorrencia OCOR-2026-003 referente ao rebaixamento da pastagem.',                 2, NULL, 3, NULL, NULL);

-- Providencia protetiva urgente anterior ao desfecho da SOL-03 (RN-P16-06, DN-P16-06)
INSERT INTO p16_solicitacoes.providencia_protetiva_urgente
    (providencia_id, solicitacao_id, area_id, fato_ocorrido, momento_fato, motivo_urgencia,
     autorizacao_previa_ref, realizado, responsavel_id, evidencia_id, justificativa_ausencia_evidencia) VALUES
(1, 3, 1, 'Rompimento de 15m de cerca divisoria adjacente ao Talhao 1.', '2026-10-27 07:30:00-03',
 'Risco iminente de entrada de bovinos e destruicao das mudas recem-implantadas.',
 'Autorizacao de entrada vigente no vinculo UP-01 e concordancia imediata do produtor Rafael Souza.',
 'Isolamento emergencial com fio eletrificado provisorio ate reparo definitivo.',
 3, NULL, 'Registro realizado sem foto imediata devido a prioridade de contencao do rebanho (DN-P16-06).');

-- ============================================================================
-- 6. SINCRONIZACAO DAS SEQUENCIAS IDENTITY APOS INSERCAO COM IDs EXPLICITOS
-- ============================================================================
DO $$
DECLARE
    r RECORD;
BEGIN
    FOR r IN
        SELECT table_schema, table_name, column_name,
               pg_get_serial_sequence(format('%I.%I', table_schema, table_name), column_name) AS seq_name
        FROM information_schema.columns
        WHERE table_schema IN ('core', 'p06_operacao', 'p12_mudas', 'p14_veterinario', 'p16_solicitacoes')
          AND is_identity = 'YES'
    LOOP
        IF r.seq_name IS NOT NULL THEN
            EXECUTE format(
                'SELECT setval(%L, COALESCE((SELECT MAX(%I) FROM %I.%I), 1), true)',
                r.seq_name, r.column_name, r.table_schema, r.table_name
            );
        END IF;
    END LOOP;
END;
$$;

COMMIT;
