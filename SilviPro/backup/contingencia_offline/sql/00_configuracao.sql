-- Diagnostico inicial do ambiente PostgreSQL (Supabase)

SELECT
    version()           AS versao_postgresql,
    current_database()  AS banco_conectado,
    current_user        AS papel_atual,
    current_timestamp   AS data_hora_servidor;

SET TIME ZONE 'America/Sao_Paulo';

SELECT extname, extversion
FROM pg_extension
ORDER BY extname;
