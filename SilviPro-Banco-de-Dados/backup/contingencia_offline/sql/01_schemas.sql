-- ============================================================================
-- PROJETO ACADEMICO DE BANCO DE DADOS - SILVIPRO (P06, P12, P14 e P16)
-- Arquivo: sql/01_schemas.sql
-- Objetivo: Criacao da arquitetura modular em 5 schemas no banco unico do
--           Supabase (1 nucleo compartilhado + 4 schemas de dominio).
-- Fundamentacao: Integracao dos modelos (Secao 6.4), DN-G03 e TR-04.
-- ============================================================================

-- Schema do nucleo compartilhado (entidades-ancora referenciadas pelos 4 modelos)
CREATE SCHEMA IF NOT EXISTS core;
COMMENT ON SCHEMA core IS
    'Nucleo institucional e operacional compartilhado pelos modelos P06, P12, P14 e P16 do SilviPro (organizacoes, unidades, vinculos, pessoas, participacoes, areas, lotes, orientacoes, atividades, ocorrencias, visitas e evidencias).';

-- Schema do Modelo P06 - Executar e conferir operacao de campo
CREATE SCHEMA IF NOT EXISTS p06_operacao;
COMMENT ON SCHEMA p06_operacao IS
    'Modelo de negocio P06: liberacoes, periodos de execucao, participantes, suspensoes, evidencias, conferencias tecnicas e avaliacoes agronomicas posteriores (Caderno v1.17, Cap. 14).';

-- Schema do Modelo P12 - Receber e conferir mudas florestais
CREATE SCHEMA IF NOT EXISTS p12_mudas;
COMMENT ON SCHEMA p12_mudas IS
    'Modelo de negocio P12: fornecedores, lotes de mudas, documentos de origem, entregas, itens recebidos, conferencias de recebimento e registro de uso em atividades de campo (Caderno v1.17, Cap. 20).';

-- Schema do Modelo P14 - Solicitar e incorporar parecer veterinario
CREATE SCHEMA IF NOT EXISTS p14_veterinario;
COMMENT ON SCHEMA p14_veterinario IS
    'Modelo de negocio P14: solicitacoes de parecer, pareceres veterinarios externos, manifestacoes versionadas, restricoes sobre lotes animais e incorporacoes ao acompanhamento (Caderno v1.17, Cap. 22).';

-- Schema do Modelo P16 - Analisar e encaminhar solicitacoes de atendimento
CREATE SCHEMA IF NOT EXISTS p16_solicitacoes;
COMMENT ON SCHEMA p16_solicitacoes IS
    'Modelo de negocio P16: solicitacoes de atendimento tecnico, complementos, triagens tecnicas, decisoes institucionais, encaminhamentos e providencias protetivas urgentes (Caderno v1.17, Cap. 24).';

-- Principio do menor privilegio: revogar privilegios padrao de PUBLIC nos 5 schemas
REVOKE ALL ON SCHEMA core             FROM PUBLIC;
REVOKE ALL ON SCHEMA p06_operacao     FROM PUBLIC;
REVOKE ALL ON SCHEMA p12_mudas        FROM PUBLIC;
REVOKE ALL ON SCHEMA p14_veterinario  FROM PUBLIC;
REVOKE ALL ON SCHEMA p16_solicitacoes FROM PUBLIC;

-- Verificacao dos schemas criados
SELECT schema_name
FROM information_schema.schemata
WHERE schema_name IN ('core', 'p06_operacao', 'p12_mudas', 'p14_veterinario', 'p16_solicitacoes')
ORDER BY schema_name;
