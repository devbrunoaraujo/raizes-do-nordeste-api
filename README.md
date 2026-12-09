# Raízes do Nordeste: API de Back-end

API REST da rede de lanchonetes nordestinas **Raízes do Nordeste**, que atende os canais APP, TOTEM, BALCÃO, PICKUP e WEB. O fluxo principal entregue é **Pedido → Pagamento (mock) → Atualização de status**, com autenticação por perfis, cardápio e estoque por unidade, fidelidade com consentimento (LGPD) e auditoria básica.

**Stack:** Java 21 · Spring Boot 4.1 · Spring Security (JWT) · Spring Data JPA/Hibernate · MySQL 8 · Lombok · springdoc (Swagger/OpenAPI) · Docker Compose.

## Evidências para correção

| Item | Onde |
|---|---|
| Repositório | https://github.com/devbrunoaraujo/raizes-do-nordeste-api |
| Swagger local | http://localhost:8080/swagger-ui.html (especificação em `/v3/api-docs`, cópia em `docs/openapi.json`) |
| Coleção Postman | `postman/raizes-do-nordeste.postman_collection.json` |
| Plano de testes | `docs/06-plano-de-testes.md` |
| Evidência da execução dos testes | `docs/evidencia-testes.png` (resultado do Collection Runner) |
| DER | `docs/02-der.md` (diagrama Mermaid) e `docs/der.png` |
| Deploy | Não há (execução local) |

## Requisitos

| Ferramenta | Versão |
|---|---|
| JDK | 21 (com JAVA_HOME configurado) |
| Docker e Docker Compose | Qualquer versão recente (sobe o MySQL 8.0) |
| Maven | Não precisa instalar: o projeto traz o Maven Wrapper (`mvnw`) |
| Postman | Opcional (para a coleção de testes) |

As dependências (Spring Web, Data JPA, Validation, Security, jjwt, springdoc, driver MySQL e Lombok) são baixadas pelo Maven na primeira execução.

> O terminal precisa enxergar o JDK 21: `java -version` deve mostrar a versão 21 e a variável `JAVA_HOME` deve apontar
> para a pasta raiz do JDK (não para `bin`). No Windows (PowerShell):
> `$env:JAVA_HOME = "C:\Program Files\Java\jdk-21"` e `$env:Path = "$env:JAVA_HOME\bin;$env:Path"`.

## Como executar

### 1. Clonar

```bash
git clone https://github.com/devbrunoaraujo/raizes-do-nordeste-api
cd raizes-do-nordeste-api
```

### 2. Variáveis de ambiente

O arquivo `.env.example` lista as variáveis. Os **valores padrão já funcionam** sem nenhuma configuração, e o Docker Compose lê o `.env` se ele existir:

```bash
cp .env.example .env      # Windows (PowerShell): Copy-Item .env.example .env
```

| Variável | Padrão | Para que serve |
|---|---|---|
| `DB_HOST`, `DB_PORT`, `DB_NAME` | `localhost`, `3306`, `raizes` | Conexão com o MySQL |
| `DB_USER`, `DB_PASSWORD` | `raizes`, `raizes123` | Usuário do banco |
| `MYSQL_ROOT_PASSWORD` | `root123` | Senha do root do container |
| `JWT_SECRET` | valor de desenvolvimento | Chave de assinatura do token (**mínimo de 32 caracteres**; a API não sobe com uma menor) |
| `JWT_EXPIRATION_MINUTES` | `60` | Validade do token |
| `SERVER_PORT` | `8080` | Porta da API (a coleção Postman assume a **8080**) |

> O Spring **não lê o `.env` sozinho**. Se você mudar algum valor, defina-o também no terminal antes de iniciar a API
> (bash: `export DB_PASSWORD=...`; PowerShell: `$env:DB_PASSWORD="..."`). Em produção, troque o `JWT_SECRET`.

### 3. Subir o banco

```bash
docker compose up -d
```

Aguarde cerca de 30 segundos até o MySQL aceitar conexões (`docker compose logs mysql` mostra `ready for connections`).

### 4. Iniciar a API

```bash
./mvnw spring-boot:run          # Windows (PowerShell/CMD): .\mvnw.cmd spring-boot:run
```

**Banco e migrations:** o projeto não usa Flyway. O Hibernate cria e atualiza as tabelas a partir das entidades (`spring.jpa.hibernate.ddl-auto=update`), então não há script de criação a executar. A API está pronta quando o log mostra `Started RaizesApiApplication`.

### 5. Criar o primeiro administrador

Só um ADMIN cria usuários internos (gerente, atendente e cozinha), e o primeiro nasce de um script SQL (única etapa fora da API). Com a API já iniciada pelo menos uma vez (para as tabelas existirem):

```bash
docker cp docs/sql/primeiro-admin.sql raizes-mysql:/tmp/admin.sql
docker exec raizes-mysql sh -c "mysql -uraizes -praizes123 raizes < /tmp/admin.sql"
```

Credenciais: **`admin@raizes.com` / `Admin@123`** (senha de bootstrap, para desenvolvimento). O script pode ser executado mais de uma vez sem duplicar o usuário.

### 6. Acessar a documentação (Swagger)

Abra **http://localhost:8080/swagger-ui.html**. Para chamar rotas protegidas:

1. Em *Autenticação*, execute `POST /auth/login` e copie o `accessToken` (apenas o token, sem a palavra `Bearer`).
2. Clique em **Authorize**, cole o token e confirme.
3. Execute os demais endpoints. O token vale por 1 hora.

### 7. Testes

**Coleção Postman (principal):** 53 requisições e 108 asserts, em 8 pastas (Auth, Unidades e Usuários, Produtos, Cardápio e Estoque, Pedidos, Pagamento e Status, Fidelidade e LGPD, Auditoria).

1. Confira que a API está no ar em `http://localhost:8080` e que o administrador do passo 5 existe.
2. No Postman, **Import** do arquivo `postman/raizes-do-nordeste.postman_collection.json`, como uma **coleção nova** (não copie as pastas para uma coleção existente).
3. Deixe o seletor de ambiente em **No Environment**.
4. Clique na coleção, em **Run**, mantenha a ordem padrão, 1 iteração, e execute.
5. Resultado esperado: **todas as requisições e asserts aprovados**. Os tokens e os ids são gravados automaticamente.

A coleção cria dados novos a cada execução (unidade, produtos e usuários com sufixo único), então pode ser repetida sem limpar o banco. As requisições usam o endereço fixo `http://localhost:8080`. Detalhes, cenários e cobertura do roteiro: `docs/06-plano-de-testes.md`.

Uma coleção completa e opcional, com 120 cenários (escopo por unidade, revogação de consentimento, anonimização e mais regras), está em `postman/raizes-do-nordeste-completa.postman_collection.json`.

**Linha de comando (opcional):** `npm install -g newman` e depois `newman run postman/raizes-do-nordeste.postman_collection.json`.

**Testes automatizados em Java:** não implementados nesta entrega. A validação é feita pela coleção Postman.

## Perfis e permissões

| Perfil | Pode |
|---|---|
| **Público** | Cadastrar-se, entrar, consultar unidades, produtos e cardápio |
| **CLIENTE** | Criar pedidos, pagar, cancelar (antes do preparo), consultar os próprios pedidos, fidelidade e dados pessoais |
| **ATENDENTE** | Pedidos e pagamentos do balcão, entregar, consultar estoque (somente da própria unidade) |
| **COZINHA** | Preparar pedidos (EM_PREPARO e PRONTO) e consultar estoque (própria unidade) |
| **GERENTE** | Produtos, cardápio, estoque e operação da própria unidade |
| **ADMIN** | Tudo, em todas as unidades; cria usuários internos; consulta a auditoria |

## Estrutura do projeto

```
src/main/java/br/com/raizesdonordeste
├── controller   rotas HTTP
├── dto          contratos de requisição e resposta
├── service      casos de uso e transações
├── entity       entidades e regras de domínio
├── enums        valores fixos (canal, status, perfil)
├── repository   acesso ao banco (Spring Data JPA)
├── gateway      pagamento simulado atrás de interface
├── security     JWT, filtro e regras de acesso
├── exception    erros de negócio e tratamento global
└── config       Swagger, criptografia de senha
docs/            requisitos, DER, diagramas, arquitetura, LGPD e plano de testes
postman/         coleção de testes
```

## Documentação

| Documento | Conteúdo |
|---|---|
| `docs/01-requisitos.md` | Requisitos funcionais, não funcionais e regras de negócio |
| `docs/02-der.md` | Modelo de dados |
| `docs/03-casos-de-uso-e-fluxos.md` | Casos de uso, feature crítica e diagramas de sequência |
| `docs/04-arquitetura-e-classes.md` | Camadas e diagrama de classes |
| `docs/05-lgpd.md` | Dados pessoais, base legal, consentimento e controles |
| `docs/06-plano-de-testes.md` | Plano e cenários de teste |
| `docs/openapi.json` | Contrato OpenAPI exportado |
| `docs/sql/primeiro-admin.sql` | Criação do primeiro administrador |

## Decisões e limitações

- **Padrão de erro único** em todas as rotas (JSON com `codigo`, `mensagem`, `caminho` e `detalhes`).
- **Pagamento simulado**: o campo `simulacao` (APROVAR, RECUSAR ou TIMEOUT) controla o resultado. O gateway real seria uma nova implementação da interface `PagamentoGateway`.
- **Idempotência** na criação de pedidos pelo cabeçalho `Idempotency-Key`.
- **Auditoria básica** das operações sensíveis (`GET /auditoria`, somente ADMIN). Não registra IP, logins que falharam nem leituras em geral.
- **Não implementado:** refresh e logout de token, troca de senha, campanhas segmentadas, retenção automática de dados e testes automatizados em Java. Justificativas nos documentos.

## Solução de problemas

| Sintoma | Causa provável |
|---|---|
| `Communications link failure` ao iniciar | O MySQL ainda não terminou de subir. Aguarde e tente de novo |
| Porta 3306 ou 8080 em uso | Outro serviço usa a porta. Pare-o ou ajuste `SERVER_PORT` e o mapeamento do Compose |
| A API não sobe e cita `app.jwt.secret` | `JWT_SECRET` com menos de 32 caracteres |
| 401 em tudo no Swagger ou no Postman | Token expirado (1 hora) ou não informado. Faça login de novo |
| Login do admin retorna 401 | O script do passo 5 não foi executado (ou foi antes de a API criar as tabelas) |
| `Table 'usuario' doesn't exist` no passo 5 | Inicie a API antes (passo 4) |
| Postman: "No response" em todas as requisições | A coleção foi copiada para outra coleção ou o endereço está errado. Importe o arquivo como coleção nova e use o Postman Desktop |
| Postman: o login funciona, mas o resto dá 401 | Há um *Environment* selecionado com tokens antigos. Escolha **No Environment** |
| Postman: falhas em cadeia depois de uma falha | Os ids e tokens dependem das requisições anteriores. Corrija a primeira que falhou |
| `JAVA_HOME environment variable is not defined correctly` | O terminal não enxerga o JDK 21. Defina o `JAVA_HOME` para a pasta raiz do JDK (veja Requisitos) |