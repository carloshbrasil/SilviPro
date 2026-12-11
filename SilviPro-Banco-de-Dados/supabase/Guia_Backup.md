# Guia de Backup, Restauracao e Contingencia — SilviPro

Este guia documenta como realizar backup, restaurar os dados ficticios ao estado inicial entre demonstracoes e executar o plano de contingencia caso haja falha de internet durante a apresentacao (Secoes 8.12, 16.2 e 16.3).

---

## 1. Restauracao Rapida dos Dados no Supabase (Sem Perder Estrutura)

Apos executar testes manuais ou demonstracoes ao vivo que alterem registros:

1. Abra o **SQL Editor** no painel do Supabase.
2. Execute o script `sql/09_restauracao_dados.sql`.
   - Ele executa `TRUNCATE ... RESTART IDENTITY CASCADE` exclusivamente nas 42 tabelas dos 5 schemas do SilviPro (`core`, `p06_operacao`, `p12_mudas`, `p14_veterinario`, `p16_solicitacoes`).
   - **Seguranca:** nao apaga tabelas, funcoes, triggers, views, policies, roles nem qualquer objeto interno do Supabase (`auth`, `storage`, `public`).
3. Em seguida, execute `sql/05_insercao_dados.sql`.
4. (Opcional) Execute `sql/07_testes_validacao.sql` para confirmar que os 24 testes retornam `APROVADO`.

---

## 2. Backup no Plano Gratuito do Supabase

No plano gratuito (*Free Tier*), o Supabase nao disponibiliza backups diarios automaticos clicaveis (recurso do plano Pro). Por isso, o projeto adota duas estrategias gratuitas e reproduziveis:

### Estrategia A — Backup Declarativo Versionado no GitHub (Recomendado)
Todos os scripts de recriacao integral (`sql/00` a `sql/05`) estao versionados no repositorio Git. Em caso de necessidade de recriar o banco em outro projeto Supabase, basta executar `00` -> `01` -> `02` -> `03` -> `04` -> `05` no SQL Editor em menos de 2 minutos.

### Estrategia B — Exportacao Logica via `pg_dump` (Arquivo Portavel)
Com a *Connection String* do Supabase (obtida em **Project Settings > Database > Connect**, usando o Session Pooler ou conexao direta IPv6/IPv4 — nunca salvar a senha no repositorio):

```bash
# Exportar apenas os 5 schemas do SilviPro (portavel, sem objetos internos do Supabase)
pg_dump "<CONNECTION_STRING_PRIVADA>" \
  --schema=core \
  --schema=p06_operacao \
  --schema=p12_mudas \
  --schema=p14_veterinario \
  --schema=p16_solicitacoes \
  --no-owner --no-acl \
  -f backup/silvipro_backup_portavel.sql
```

Uma copia portavel validada de estrutura + dados ja foi gerada e incluida em `backup/silvipro_backup_portavel.sql`.

---

## 3. Plano de Contingencia (Apresentacao Sem Internet)

Caso a rede da universidade falhe durante a apresentacao ao professor, utilize a copia local deste repositorio seguindo duas opcoes:

### Opcao 1 — Apresentacao com Evidencias Locais e Diagramas Offline
1. Abra os diagramas em alta resolucao na pasta `diagramas/exportacoes/` (`.png` e `.svg`) ou no Draw.io Desktop (`diagramas/*.drawio`).
2. Apresente os scripts SQL completos (`sql/01` a `sql/09`) diretamente em editor local.
3. Apresente os logs reais de execucao das consultas e dos 24 testes em `evidencias/resultados/saida_06_consultas_manipulacao.txt` e `evidencias/resultados/saida_07_testes_validacao.txt`, alem das capturas de tela previamente salvas em `evidencias/`.

### Opcao 2 — Restauracao em PostgreSQL Local (Demonstracao ao Vivo Sem Internet)
Caso o notebook possua PostgreSQL local instalado (versoes 15 a 18):

```powershell
# 1. Criar banco local temporario
psql -U postgres -c "CREATE DATABASE silvipro_contingencia;"

# 2. Executar os scripts originais na mesma ordem do Supabase (01 a 05)
psql -U postgres -d silvipro_contingencia -v ON_ERROR_STOP=1 -f sql/01_schemas.sql
psql -U postgres -d silvipro_contingencia -v ON_ERROR_STOP=1 -f sql/02_tabelas.sql
psql -U postgres -d silvipro_contingencia -v ON_ERROR_STOP=1 -f sql/03_regras_negocio.sql
psql -U postgres -d silvipro_contingencia -v ON_ERROR_STOP=1 -f sql/04_usuarios_permissoes.sql
psql -U postgres -d silvipro_contingencia -v ON_ERROR_STOP=1 -f sql/05_insercao_dados.sql

# 3. Ou restaurar diretamente o dump portavel + script de seguranca
psql -U postgres -d silvipro_contingencia -v ON_ERROR_STOP=1 -f backup/silvipro_backup_portavel.sql
psql -U postgres -d silvipro_contingencia -v ON_ERROR_STOP=1 -f sql/04_usuarios_permissoes.sql
```

Apos a restauracao local, todos os blocos do arquivo `sql/08_demonstracao.sql` funcionam de maneira identica ao Supabase.
