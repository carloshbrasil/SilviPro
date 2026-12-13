# Guia de Configuracao do Ambiente Supabase — SilviPro

Este tutorial orienta passo a passo a configuracao do banco de dados **SilviPro** (modelos P06, P12, P14 e P16) utilizando o **PostgreSQL** hospedado e administrado na plataforma **Supabase** (plano gratuito / *Free Tier*), sem necessidade de instalacao local de PostgreSQL ou pgAdmin.

> **Seguranca de credenciais:** Nunca armazene senhas do banco, *Connection Strings*, chaves `service_role` ou tokens privados em arquivos do GitHub ou no documento academico.

---

## 1. Criacao de Conta no Supabase

1. Acesse [https://supabase.com](https://supabase.com) e clique em **Start your project**.
2. Crie a conta utilizando sua conta do **GitHub** (recomendado para integracao academica) ou e-mail institucional.
3. Confirme o e-mail de verificacao, caso solicitado.
4. Na tela inicial, aceite a criacao da sua **Organization** (ex.: `Equipe-SilviPro-BD`) mantendo o plano **Free** (US\$ 0/mes).

---

## 2. Criacao do Projeto

1. No painel da organizacao, clique em **New project**.
2. Preencha os campos:
   - **Name:** `silvipro-bd`
   - **Database Password:** clique em **Generate a password**, copie e guarde em um gerenciador de senhas privado (nao cole em arquivos do repositorio).
   - **Region:** selecione `South America (São Paulo) — sa-east-1` para menor latencia durante a apresentacao ao vivo.
3. Clique em **Create new project** e aguarde cerca de 1 a 2 minutos ate o provisionamento automatico da instancia PostgreSQL concluir.

---

## 3. Configuracao Inicial do Projeto

1. No menu lateral esquerdo, acesse **Project Settings > Database**.
2. Verifique que o banco principal (`postgres`) ja esta provisionado — nao e necessario criar outro banco de dados.
3. Em **Project Settings > API > Data API Settings**, caso deseje expor os schemas personalizados no futuro, mantenha apenas o necessario; para este trabalho focado em SQL/SGBD, a operacao ocorre diretamente no **SQL Editor** e **Table Editor**.
4. Nota de plano gratuito: projetos gratuitos sem atividade por 7 dias consecutivos podem ser pausados automaticamente pelo Supabase. Na semana da apresentacao, acesse o painel ao menos uma vez e confirme que o projeto esta com status **Active** (caso pausado, clique em **Restore project**).

---

## 4. Acesso ao SQL Editor

1. No menu lateral esquerdo do painel do Supabase, clique no icone **SQL Editor**.
2. Clique em **+ New query** para abrir uma nova aba de consulta.
3. Opcionalmente, organize as consultas em pastas no painel esquerdo (ex.: `01_Instalacao`, `02_Testes`, `03_Apresentacao`).

---

## 5. Execucao dos Scripts SQL na Ordem Correta

Execute os arquivos da pasta `sql/` estritamente na sequencia abaixo, copiando o conteudo de cada arquivo para uma nova aba do **SQL Editor** e clicando em **Run** (ou `Ctrl + Enter`):

| Ordem | Arquivo | Finalidade | Observacao |
| :--- | :--- | :--- | :--- |
| 1 | `sql/00_configuracao.sql` | Verifica versao PostgreSQL, fuso horario e extensoes | Nao cria outro banco |
| 2 | `sql/01_schemas.sql` | Cria os 5 schemas (`core`, `p06_operacao`, `p12_mudas`, `p14_veterinario`, `p16_solicitacoes`) e revoga `PUBLIC` | Deve retornar 5 schemas |
| 3 | `sql/02_tabelas.sql` | Cria as 42 tabelas em 3FN, PKs, FKs, CHECKs, UNIQUEs e indices | Nenhuma tabela criada em `public` |
| 4 | `sql/03_regras_negocio.sql` | Cria 9 funcoes/triggers de regras de negocio e 5 views com `security_invoker = true` | Garante maquinas de estado e limites |
| 5 | `sql/04_usuarios_permissoes.sql` | Cria 6 papeis `NOLOGIN NOBYPASSRLS`, aplica `GRANT`/`REVOKE` e ativa RLS + FORCE RLS | Nao altera `anon`/`authenticated`/`service_role` |
| 6 | `sql/05_insercao_dados.sql` | Povoa a base com dados ficticios coerentes dos 4 modelos e sincroniza sequencias | Base pronta para consultas e testes |
| 7 | `sql/06_consultas_manipulacao.sql` | Demonstra SELECT, JOIN, GROUP BY, subconsultas, INSERT, UPDATE, DELETE e transacoes | Blocos de demonstracao usam ROLLBACK |
| 8 | `sql/07_testes_validacao.sql` | Executa 24 testes automatizados (9 positivos + 15 negativos) com `SET LOCAL ROLE` | Deve exibir `24 aprovados / 0 reprovados` |

---

## 6. Acesso ao Table Editor

1. No menu lateral esquerdo, clique em **Table Editor**.
2. No canto superior esquerdo do Table Editor, localize o seletor **schema** (por padrao mostra `public`).
3. Troque o seletor para cada um dos cinco schemas criados:
   - `core` (13 tabelas)
   - `p06_operacao` (8 tabelas)
   - `p12_mudas` (8 tabelas)
   - `p14_veterinario` (7 tabelas)
   - `p16_solicitacoes` (6 tabelas)

---

## 7. Visualizacao de Tabelas e Registros

1. Selecione qualquer tabela no **Table Editor** (ex.: `core.atividade_manejo` ou `p12_mudas.item_entrega`).
2. Utilize os controles **Filter** e **Sort** para inspecionar registros por status ou unidade produtiva durante a apresentacao.
3. Evite editar registros diretamente pelo Table Editor durante testes de seguranca, pois o painel opera com privilegio administrativo; utilize o **SQL Editor** com `SET LOCAL ROLE` para demonstrar restricoes de papel.

---

## 8. Acesso ao Schema Visualizer

1. No menu lateral esquerdo, clique em **Database > Schema Visualizer**.
2. No seletor de schema no topo, alterne entre `core`, `p06_operacao`, `p12_mudas`, `p14_veterinario` e `p16_solicitacoes`.
3. O Supabase renderiza automaticamente as tabelas, colunas, chaves primarias e linhas de chave estrangeira diretamente a partir do catalogo do PostgreSQL — excelente recurso visual durante a apresentacao ao professor.

---

## 9. Configuracao e Conferencia de Papeis e Permissoes

1. Os 6 papeis de negocio (`silvipro_gestor`, `silvipro_tecnico`, `silvipro_resp_tecnica`, `silvipro_operador`, `silvipro_produtor` e `silvipro_admin_org`) sao criados automaticamente pelo script `sql/04_usuarios_permissoes.sql`.
2. Para inspecionar no painel do Supabase, acesse **Database > Roles** e confirme que todos aparecem com **Bypass RLS = false** (`NOBYPASSRLS`).
3. Consulte [Guia_Seguranca.md](Guia_Seguranca.md) para detalhes sobre a alternancia de papeis via `SET LOCAL ROLE` no SQL Editor.

---

## 10. Configuracao e Conferencia de Politicas RLS

1. No painel lateral, acesse **Authentication > Policies** (ou **Database > Policies**, conforme a versao da interface).
2. Alterne o seletor de schema para `core`, `p06_operacao`, `p12_mudas`, `p14_veterinario` e `p16_solicitacoes`.
3. Confirme que todas as tabelas com escopo de unidade ou organizacao exibem **RLS Enabled** e suas respectivas politicas `pol_*` criadas pelo script `sql/04_usuarios_permissoes.sql`.

---

## 11. Compartilhamento do Ambiente com os Integrantes do Grupo

1. No painel principal do Supabase, clique no nome da **Organization** no topo esquerdo e acesse **Team** (ou **Organization Settings > Team**).
2. Clique em **Invite member**, informe o e-mail da conta Supabase de cada integrante do grupo e selecione a funcao **Developer** (ou **Owner**).
3. Cada integrante aceita o convite por e-mail e passa a acessar o mesmo projeto `silvipro-bd` no navegador, sem precisar compartilhar senhas pessoais.
4. Recomenda-se que alteracoes nos arquivos SQL sejam sempre versionadas no **GitHub** antes de serem executadas no projeto compartilhado.

---

## 12. Backup e Restauracao de Dados

- **Restauracao rapida para estado limpo (entre ensaios e apresentacoes):** execute `sql/09_restauracao_dados.sql` seguido de `sql/05_insercao_dados.sql` no SQL Editor.
- **Backup portavel completo:** consulte os procedimentos detalhados em [Guia_Backup.md](Guia_Backup.md), incluindo o uso do arquivo `backup/silvipro_backup_portavel.sql` como plano de contingencia offline.
