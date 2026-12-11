-- ============================================================================
-- PROJETO ACADEMICO DE BANCO DE DADOS - SILVIPRO (P06, P12, P14 e P16)
-- Arquivo: sql/00_configuracao.sql
-- Objetivo: Verificacao e preparacao inicial do ambiente PostgreSQL no Supabase.
-- Compatibilidade: Supabase Cloud (PostgreSQL 15+) e PostgreSQL local (15-18).
--
-- NOTA IMPORTANTE SOBRE O SUPABASE:
-- O banco PostgreSQL principal (postgres) ja e provisionado automaticamente
-- na criacao do projeto no Supabase. Por isso, este script NAO executa
-- CREATE DATABASE nem altera papeis internos da plataforma (anon, authenticated,
-- service_role, supabase_admin).
-- ============================================================================

-- 1. Verificacao da versao do SGBD, banco conectado e usuario administrativo
SELECT
    version()           AS versao_postgresql,
    current_database()  AS banco_conectado,
    current_user        AS papel_atual,
    current_timestamp   AS data_hora_servidor;

-- 2. Padronizacao de fuso horario na sessao (horario de Brasilia)
SET TIME ZONE 'America/Sao_Paulo';

-- 3. Conferencia de extensoes padrao disponiveis no ambiente
SELECT extname, extversion
FROM pg_extension
ORDER BY extname;

-- 4. Nota sobre search_path:
-- Os scripts do SilviPro utilizam nomes totalmente qualificados (schema.tabela)
-- para garantir clareza, previsibilidade e compatibilidade total com o SQL Editor
-- e com o Schema Visualizer do Supabase.
