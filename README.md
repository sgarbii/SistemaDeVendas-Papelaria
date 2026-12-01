# Papelaria Online

**MVP do Sistema de Vendas de Papelaria Online**: projeto final de ECOT11A (Laboratório de Engenharia de Software I), UNIFEI.
**Autor:** Gabriel Ribeiro Sgarbi, Engenharia de Computação.

Loja virtual de uma papelaria que vende só pela internet. O visitante navega e busca produtos sem login.
O cliente monta um carrinho salvo no banco, com reserva de estoque de 15 minutos, compra com pagamento
simulado e avalia o que comprou. O administrador gerencia produtos, categorias, pedidos e avaliações num painel separado.

- **Documento de requisitos:** [docs/Documento_de_Requisitos.pdf](docs/Documento_de_Requisitos.pdf)
- **Segurança (ameaças e proteções):** [docs/SEGURANCA.md](docs/SEGURANCA.md)
- **Casos de teste e testes de segurança:** [tests/CASOS_DE_TESTE.md](tests/CASOS_DE_TESTE.md)
- **Site publicado:** [https://sistema-papelaria.netlify.app](https://sistema-papelaria.netlify.app)
- **Conta de administrador para avaliação:** o e-mail e a senha vão no texto da entrega do SIGAA (não ficam no repositório).

## Funcionalidades por nível (seção 9.4)

| Nível | Funcionalidades | Requisitos |
|---|---|---|
| **Básico** | Cadastro e login com aceite do termo; página inicial com busca e categorias; página do produto; carrinho; finalizar compra com pagamento simulado; Meus pedidos | RF01, RF03, RF04, RF06 |
| **Intermediário** | Edição de perfil e exclusão de conta (LGPD); dados guardados no PostgreSQL; CRUD de produtos (com imagem) e categorias no painel; mudança de status dos pedidos | RF05, RF07, RE01 |
| **Avançado** | Regras automatizadas: reserva de 15 min (pg_cron) e conferência na finalização; avaliações só de quem comprou, com edição em até 7 dias. API externa: CEP pelo ViaCEP. **Dashboard de vendas** no painel: faturamento, pedidos, ticket médio e itens vendidos com comparação ao período anterior (7, 30 ou 90 dias), gráfico de faturamento por dia, pedidos por situação, vendas por categoria, mais vendidos, estoque baixo, **pedidos novos em tempo real** (Supabase Realtime) e **relatório em CSV** | RF02, RN01, RN02, RN04, RNF16 |

Fora do MVP (seção 11): pagamento real, bloqueio de conta (RN03), variações de cor e modelo, e frete.

## Tecnologias

- HTML5, CSS3 e JavaScript puro (ES6 com módulos), sem framework e sem bundler no site
- [supabase-js](https://supabase.com/docs/reference/javascript) **2.112.4** (versão fixa), copiado para `js/vendor/`
- Supabase: Auth, API REST, Storage e PostgreSQL com RLS, funções PL/pgSQL e pg_cron
- ViaCEP (endereço pelo CEP), Netlify (hospedagem) e Vitest (testes de unidade)
- Fontes Young Serif e Atkinson Hyperlegible (licença OFL), servidas pelo próprio site
- Gráficos do dashboard desenhados em SVG pelo próprio código (sem biblioteca externa)

## Processo de desenvolvimento

O sistema foi construído de forma **guiada pela especificação**: primeiro o que o cliente precisa, depois o código.
Cada etapa produziu um artefato que a seguinte usou como base.

1. **Levantamento com o cliente** (Lab 1): entrevista, problemas reais e prioridades.
2. **Requisitos** (Lab 2): RU, RF, RNF com métricas que podem ser medidas, regras de negócio, requisito legal (LGPD),
   matriz de rastreabilidade e cenários com fluxos alternativos e de exceção.
3. **Modelos UML** (Lab 3): casos de uso, classes, sequência e máquina de estados. As tabelas, funções e
   regras do banco saíram diretamente desses diagramas.
4. **Planejamento** (Lab 4): Scrum com sprints de 2 semanas e quadro Kanban.
5. **Arquitetura e segurança antes do código**: as regras de negócio e de permissão ficam no banco (RLS e
   funções PL/pgSQL), nunca só no navegador; a tabela ameaça → proteção está em [docs/SEGURANCA.md](docs/SEGURANCA.md).
6. **Implementação do MVP** nos três níveis do roteiro, sempre conferindo o código contra o documento de requisitos.
7. **Verificação**: testes de unidade (Vitest), roteiro de casos de teste e de segurança, revisão de qualidade com
   métricas e auditoria de segurança.

### Ferramentas de IA

O código foi desenvolvido com a ajuda do **Claude Code** (Anthropic), usado como par de programação: as decisões de
requisitos, arquitetura, regras de negócio e segurança são do autor, e cada mudança foi revisada, testada e conferida
contra a especificação antes de entrar no repositório. As fotos dos produtos, os banners, as ilustrações e os ícones
foram gerados com a ajuda do **ChatGPT**, a partir de prompts escritos para manter a paleta e o estilo da loja.

No Claude Code foram usadas *skills* (roteiros especializados) para dar método a cada tipo de tarefa:

| Skill | Uso neste projeto |
|---|---|
| `frontend-design` | Direção visual da loja: banner com a foto da mesa de estudos, categorias com foto, estados vazios ilustrados e layout do dashboard |
| `clean-code-quality` | Refatoração guiada por métricas (complexidade ciclomática, tamanho das funções, dependências), com testes de caracterização antes de cada mudança |
| `security-audit` | Auditoria de segurança: histórico do Git, dependências, RLS, permissões por coluna e cabeçalhos HTTP. Encontrou e corrigiu a exposição de `cliente_id` nas avaliações (migration `12`) |

Resultado medido da revisão de qualidade: testes de unidade de 55 para 92, funções com complexidade acima de 10
de 3 para 1, funções com mais de 30 linhas de 12 para 5, e nenhuma dependência circular entre módulos.

**Este projeto virou um método.** A forma de trabalho usada aqui, de entrevista e requisitos até UML, arquitetura,
segurança, plano de testes e MVP, foi depois organizada pelo autor na skill **`arquiteto-software`**, que conduz
qualquer projeto de software por essas mesmas etapas.

## Organização das pastas

```
papelaria-projeto/
├── commit/     ← ESTE repositório Git (só o que pode ir para o GitHub público)
└── privado     ← pasta irmã, FORA do Git: chaves secretas, senhas, contas de teste, dumps
```

Dentro de `commit/`:

```
index.html, produto.html, carrinho.html, pedidos.html, perfil.html, login.html
admin/                 painel (dashboard de vendas, produtos, categorias, pedidos, avaliações)
css/tema.css           ÚNICO lugar com as cores e fontes
img/                   fotos dos produtos e categorias, banner, ilustrações e ícones (WEBP)
js/config.js           URL e chave PÚBLICA do Supabase
js/services/           acesso ao Supabase: supabase, auth, produtos, carrinho, pedidos, cep, avaliacoes, admin
js/views/              código de cada tela
js/utils/              formatação, validação, escape de HTML, cálculos do carrinho e do dashboard
js/vendor/             supabase-js empacotado (gerado por npm run vendor)
fonts/                 fontes locais e suas licenças
supabase/migrations/   tabelas, funções, RLS, Storage, pg_cron, seed e Realtime (rodar em ordem)
supabase/dados-demo/   pedidos de demonstração para o dashboard (opcional)
scripts/               verificador de segredos, hook de pre-commit, cópia do vendor e build do Netlify
tests/                 testes Vitest e roteiro CT01–CT15 e CS01–CS11
docs/                  documento de requisitos e SEGURANCA.md
```

As regras de segurança e de negócio ficam **no banco** (RLS e funções), nunca só no navegador.
Veja [docs/SEGURANCA.md](docs/SEGURANCA.md).

## Como rodar localmente (Windows)

Pré-requisitos: [Node.js](https://nodejs.org) 20 ou mais novo, [Git](https://git-scm.com) e uma conta gratuita no [Supabase](https://supabase.com).

### 1. Criar o projeto no Supabase
Em supabase.com → **New project**. Escolha um nome, uma senha do banco e a região (São Paulo).
**Guarde a senha do banco só na pasta privada**, nunca no repositório. Deixe a **Data API** ligada.

### 2. Rodar as migrations em ordem
No painel: **SQL Editor** → **New query**. Abra cada arquivo de `supabase/migrations/`, cole o conteúdo e clique em **Run**, **nesta ordem**:

`01_tabelas` → `02_perfis_e_admin` → `03_carrinho` → `04_pedidos` → `05_avaliacoes` → `06_rls` → `07_storage` → `08_pg_cron` → `09_seed` → `10_ajustes_security_advisor` → `11_fotos_e_tempo_real` → `12_colunas_das_avaliacoes`

A `10` aplica as correções do Security Advisor do Supabase (veja [docs/SEGURANCA.md](docs/SEGURANCA.md)).
A `11` troca as imagens do seed pelas fotos WEBP e liga o Realtime na tabela `pedidos` (o dashboard avisa na hora quando chega um pedido).
A `12` é uma correção de segurança: a API deixa de mostrar quem escreveu cada avaliação (`cliente_id`).

**Opcional, para a apresentação:** `supabase/dados-demo/pedidos_demo.sql` cria cerca de 180 pedidos anônimos nos últimos 90 dias,
para o dashboard ter gráficos. Não mexe no estoque. O próprio arquivo traz o comando para apagar esses pedidos depois.
Migrations já aplicadas não são editadas: cada mudança no banco entra num arquivo novo, com o próximo número.

### 3. Ativar o pg_cron
Antes do arquivo `08_pg_cron.sql`: **Database → Extensions** → procure `pg_cron` → **Enable**.
Depois de rodar o 08, confira com `select * from cron.job;`: deve aparecer `liberar-reservas-vencidas`.

### 4. Configurar a autenticação (RNF13)
- **Authentication → Sign In / Providers → Email:**
  - **Confirm email** ligado;
  - **Minimum password length = 8**.
- **Tempo do token = 1 h:** em **Project Settings → JWT Keys** (em painéis antigos, **Authentication → Settings**),
  confira **Access token expiry = 3600** segundos (é o padrão). O supabase-js renova o token sozinho.
- **Authentication → URL Configuration:**
  - **Site URL:** `http://localhost:3000` (depois do deploy, troque pelo endereço do Netlify);
  - **Redirect URLs:** `http://localhost:3000/**` e, depois do deploy, `https://SEU-SITE.netlify.app/**`. Nenhum outro endereço.
- **Authentication → Rate Limits:** mantenha os valores padrão. Eles limitam as tentativas de login e cadastro (proteção contra força bruta).

### 5. Conferir o bucket de imagens
O `07_storage.sql` já cria o bucket público `produtos`: só PNG, JPEG e WEBP de até 2 MB, com upload só pelo admin.
Confira em **Storage → produtos → Configuration**.

### 6. Preencher `js/config.js`
Em **Project Settings → API Keys** (ou no botão **Connect**), copie a **Project URL** e a chave **anon / publishable**:

```js
export const SUPABASE_URL = 'https://xxxxxxxx.supabase.co';
export const SUPABASE_CHAVE_PUBLICA = 'sb_publishable_... (ou eyJhbGciOi...)';
```

Essa chave é **pública por design** e pode ir para o GitHub, porque a proteção real é o RLS.
**Nunca** use aqui a *secret key* / *service_role*.

### 7. Instalar as ferramentas e o verificador de segredos
No PowerShell, dentro da pasta `commit`:

```powershell
npm install
```

O `npm install` também instala o **hook de pre-commit**: antes de cada commit o Git roda o verificador de segredos e bloqueia o commit se achar chave secreta, senha ou JWT que não seja anon.

### 8. Promover um usuário a admin
Crie sua conta **pelo site** e confirme o e-mail. Não use o "Add user" do painel: o banco exige o aceite do termo.
Depois rode no SQL Editor:

```sql
update perfis set papel = 'admin'
 where id = (select id from auth.users where email = 'seu-email@exemplo.com');
```

Saia e entre de novo. O menu da conta passa a mostrar **Painel do administrador**.
Não existe tela nem função para virar admin; só este comando no painel.

### 9. Subir o servidor local
Os módulos ES não funcionam abrindo o arquivo direto (`file://`). Na pasta `commit`:

```powershell
npx serve -l 3000
```

Abra **http://localhost:3000**. O arquivo `serve.json` mantém os endereços com `.html`, abre a loja em `/` e desliga a listagem de pastas.

Se a porta 3000 estiver ocupada, use outra (por exemplo `npx serve -l 5500`) e troque também a **Site URL** e as
**Redirect URLs** do Supabase (passo 4) para essa porta. Senão, o link de confirmação do e-mail não volta para a loja.
Outra opção é a extensão **Live Server** do VS Code, com a pasta `commit` aberta como raiz.

## Antes de cada commit

```powershell
npm run verificar     # procura segredos em todos os arquivos
git status            # confira a lista do que vai entrar
```

- Faça `git add` só de dentro da pasta `commit`.
- Se um segredo chegar a ir para o GitHub, apagar o arquivo **não basta**: troque a chave
  (Project Settings → API Keys) e a senha do banco (Project Settings → Database) no Supabase.

## Deploy no Netlify

1. Suba o repositório (pasta `commit`) para o GitHub, com `js/config.js` preenchido.
2. No `netlify.toml`, troque as ocorrências de `SEU-PROJETO` pelo id do seu projeto (o mesmo de `js/config.js`), inclusive no `wss://` do Realtime.
   O build confere isso e **falha de propósito** se a CSP e o `config.js` não apontarem para o mesmo projeto.
3. Em [app.netlify.com](https://app.netlify.com): **Add new site → Import an existing project → GitHub**, escolha o repositório e clique em **Deploy**.
   As configurações de build vêm do `netlify.toml`, que publica só os arquivos do site.
4. No Supabase, em **Authentication → URL Configuration**, coloque o endereço do Netlify em **Site URL** e em **Redirect URLs**.
5. Confira os cabeçalhos de segurança (CS10) e cole o link no topo deste README.

## Testes

```powershell
npm test              # testes de unidade (Vitest)
npm run verificar     # verificador de segredos
```

Os testes de unidade cobrem subtotal e total do carrinho, validação de e-mail, senha e do formulário de produto, comentário obrigatório,
formatação de preço e CEP, escape de HTML, validação de `imagem_url`, redirecionamento seguro, tradução dos erros do banco
e as contas do dashboard (faturamento, comparação entre períodos, gráficos e relatório CSV).

Os casos de teste CT01 a CT17 e os testes de segurança CS01 a CS12, com os passos e os comandos SQL, estão em
[tests/CASOS_DE_TESTE.md](tests/CASOS_DE_TESTE.md). Os casos que dependem do banco rodam de uma vez pela
[bateria SQL](tests/bateria_sql.sql): cole o arquivo no SQL Editor do Supabase e clique em **Run**. Ela devolve
uma tabela PASSOU/FALHOU e desfaz tudo o que testou.

**Resultado da execução (30/11/2026):** os 92 testes de unidade, os 17 casos de teste e os 12 testes de segurança
passaram no sistema publicado. No Lighthouse, a página inicial tem acessibilidade 100 e boas práticas 93, e o
securityheaders.com dá nota A+ aos cabeçalhos de segurança.

## Atualizar o supabase-js

A versão fica fixa no `package.json` (nunca "latest"). Para trocar: mude a versão de `@supabase/supabase-js`,
rode `npm install` e `npm run vendor`, que gera de novo `js/vendor/supabase-js.js` e mostra o hash do arquivo.
