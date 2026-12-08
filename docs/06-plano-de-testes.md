# Plano de testes

Plano de testes da API Raízes do Nordeste. **Gerado a partir da mesma definição da coleção Postman**, então cada cenário abaixo corresponde a uma requisição da coleção (coluna *Evidência*), com asserts automáticos.

## 1. Resumo

| Item | Quantidade |
|---|---|
| Cenários (requisições da coleção) | 53 |
| Positivos (resposta 2xx) | 41 |
| Negativos (erros e regras de negócio, 4xx e 5xx) | 12 |
| Asserts automáticos | 108 |

Esta versão cobre cada exigência do roteiro e o fluxo principal. 
O roteiro exige no mínimo 10 cenários, sendo 6 positivos e 4 negativos. Aqui há 41 positivos e 12 negativos, e muitos dos positivos são etapas de preparação que também são verificadas (status e campos da resposta).

## 2. Como executar

**Pré-requisitos**

1. MySQL no ar: `docker compose up -d`
2. API no ar: `./mvnw spring-boot:run` (http://localhost:8080). O Hibernate cria as tabelas.
3. Primeiro administrador (única etapa fora da API, porque só um ADMIN cria usuários internos):

```bash
docker cp docs/sql/primeiro-admin.sql raizes-mysql:/tmp/admin.sql
docker exec raizes-mysql sh -c "mysql -uraizes -praizes123 raizes < /tmp/admin.sql"
```

Credenciais do administrador: `admin@raizes.com` / `Admin@123`.

**No Postman**

1. *Import* e selecione `postman/raizes-do-nordeste.postman_collection.json`.
2. Clique na coleção e em **Run**. Mantenha a ordem das requisições, que é a ordem das pastas (cada pasta usa dados criados pelas anteriores), com 1 iteração e sem atraso.
3. Clique em **Run Raízes do Nordeste**. O resultado esperado é **todas as requisições e todos os asserts aprovados**.

A coleção usa apenas o administrador e um cliente criado por ela mesma; o administrador executa as etapas de gerente, cozinha e atendente.

Endereço: as requisições usam `http://localhost:8080` (porta 8080). Variáveis da coleção: `adminEmail`, `adminSenha` e `senha`, criadas pela própria primeira requisição se não existirem. Os tokens e os ids são gravados automaticamente durante a execução.

> **Importe como uma coleção nova** (*Import*). Não copie as pastas para uma coleção existente e nenhum *Environment* deve estar selecionado.

**Pela linha de comando (opcional)**

```bash
npm install -g newman
newman run postman/raizes-do-nordeste.postman_collection.json
```

**Repetição:** cada execução cria uma unidade, produtos e usuários novos (o sufixo `runId` nos e-mails evita conflito), então a coleção pode ser executada de novo sem limpar o banco. Para partir de um banco vazio: `docker compose down -v`, subir de novo e repetir o passo do administrador.

**Alternativa manual:** o Swagger (`/swagger-ui.html`) permite executar qualquer endpoint isoladamente (botão *Authorize* com o token do login).

## 3. Cobertura dos cenários obrigatórios do roteiro (item 8.3)

| Exigência | Cenários |
|---|---|
| a) Login válido (token) | T01 |
| a) Acesso sem token (401) | T02 |
| a) Perfil sem permissão (403) | T10 |
| b) Campo obrigatório ausente (422) | T09, T26 |
| b) Tipo ou formato inválido (400/422) | T09, T27 |
| c) Pedido com itens válidos (201) | T18 |
| c) Produto, unidade ou usuário inexistente (404) | T11, T28 |
| c) Estoque insuficiente (409) | T29 |
| d) Pagamento aprovado atualiza o status | T32 |
| d) Pagamento recusado com status e mensagem coerentes | T30 |
| e) Ação sensível gera registro | T52, T53 |
| Filtro de pedidos por `canalPedido` (exigência do domínio multicanal) | T24, T25 |
| Idempotência do pedido | T20, T21 |

## 4. Cenários

Formato: ID, cenário, método e rota, pré-condição, entrada, saída esperada (status e pontos da resposta) e evidência (pasta e nome da requisição na coleção). O texto `{{variavel}}` é preenchido pela coleção com os ids criados na própria execução.

### 01 Auth

Login, token JWT e rotas protegidas sem credencial válida.

| ID | Cenário | Método e rota | Pré-condição | Entrada | Esperado | Evidência |
|---|---|---|---|---|---|---|
| T01 | Login válido (admin) | `POST /auth/login` | Sem token. Primeiro administrador inserido no banco (docs/sql/primeiro-admin.sql) | `{"email":"{{adminEmail}}","senha":"{{adminSenha}}"}` | 200. accessToken, tokenType Bearer e role ADMIN | `01 Auth / T01 Login válido (admin) → 200` |
| T02 | Acesso sem token | `GET /pedidos` | Sem token | — | 401. Erro padronizado NAO_AUTENTICADO | `01 Auth / T02 Acesso sem token → 401` |

### 02 Unidades e Usuários

Prepara a unidade, os funcionários e os clientes usados nas pastas seguintes e testa o controle de perfis.

| ID | Cenário | Método e rota | Pré-condição | Entrada | Esperado | Evidência |
|---|---|---|---|---|---|---|
| T03 | Criar unidade (admin) | `POST /unidades` | Autenticado como ADMIN | `{"nome":"Raízes Boa Viagem","cidade":"Recife","uf":"pe"}` | 201. uf normalizada para PE, ativa=true e cabeçalho Location | `02 Unidades e Usuários / T03 Criar unidade (admin) → 201` |
| T04 | Cadastro público de cliente | `POST /auth/register` | Sem token | `{"nome":"Maria Cliente","email":"cliente.{{runId}}@raizes.com","senha":"{{senha}}"}` | 201. role CLIENTE, sem senha na resposta | `02 Unidades e Usuários / T04 Cadastro público de cliente → 201` |
| T05 | Login cliente | `POST /auth/login` | Sem token | `{"email":"cliente.{{runId}}@raizes.com","senha":"{{senha}}"}` | 200. accessToken do perfil CLIENTE | `02 Unidades e Usuários / T05 Login cliente → 200` |

### 03 Produtos

CRUD do catálogo, paginação, exclusão lógica e permissões.

| ID | Cenário | Método e rota | Pré-condição | Entrada | Esperado | Evidência |
|---|---|---|---|---|---|---|
| T06 | Criar produto 1 | `POST /produtos` | Autenticado como ADMIN | `{"nome":"Tapioca de queijo coalho","descricao":"Tapioca recheada com queijo coalho","categoria":"Tapiocas","preco":12}` | 201. Produto ativo com preço 12 | `03 Produtos / T06 Criar produto 1 → 201` |
| T07 | Criar produto 2 | `POST /produtos` | Autenticado como ADMIN | `{"nome":"Cuscuz recheado","descricao":"Cuscuz com carne de sol","categoria":"Cuscuz","preco":14.5}` | 201. Produto ativo com preço 14,50 | `03 Produtos / T07 Criar produto 2 → 201` |
| T08 | Listar produtos com paginação | `GET /produtos` | Sem token. Rota pública | `?page=1&limit=3` | 200. No máximo 3 itens, page=1, limit=3; o produto desativado não aparece | `03 Produtos / T08 Listar produtos com paginação → 200` |
| T09 | Campos obrigatórios ausentes e preço negativo | `POST /produtos` | Autenticado como ADMIN | `{"categoria":"Tapiocas","preco":-5}` | 422. Validação: detalhes cita nome e preco | `03 Produtos / T09 Campos obrigatórios ausentes e preço negativo → 422` |
| T10 | Cliente tenta criar produto | `POST /produtos` | Autenticado como CLIENTE | `{"nome":"Indevido","descricao":"x","categoria":"x","preco":1}` | 403. Somente gerente e admin criam produto | `03 Produtos / T10 Cliente tenta criar produto → 403` |
| T11 | Produto inexistente | `GET /produtos/999999` | Sem token | — | 404. Produto 999999 não existe | `03 Produtos / T11 Produto inexistente → 404` |

### 04 Cardápio e Estoque

O que cada unidade vende, preço local, disponibilidade e saldo por unidade.

| ID | Cenário | Método e rota | Pré-condição | Entrada | Esperado | Evidência |
|---|---|---|---|---|---|---|
| T12 | Adicionar produto 1 ao cardápio | `POST /unidades/{{unidadeId}}/cardapio` | Autenticado como ADMIN | `{"produtoId":{{produtoId}}}` | 201. preco = 12 (do catálogo), disponivel=true | `04 Cardápio e Estoque / T12 Adicionar produto 1 ao cardápio → 201` |
| T13 | Adicionar produto 2 com preço local | `POST /unidades/{{unidadeId}}/cardapio` | Autenticado como ADMIN | `{"produtoId":{{produto2Id}},"precoLocal":15}` | 201. preco = 15 (preço local vence o do catálogo) | `04 Cardápio e Estoque / T13 Adicionar produto 2 com preço local → 201` |
| T14 | Cardápio público da unidade | `GET /unidades/{{unidadeId}}/cardapio` | Sem token. Rota pública | — | 200. Produtos 1 e 2 no cardápio da unidade | `04 Cardápio e Estoque / T14 Cardápio público da unidade → 200` |
| T15 | Entrada de estoque do produto 1 | `POST /unidades/{{unidadeId}}/estoque/movimentacoes` | Autenticado como ADMIN | `{"produtoId":{{produtoId}},"tipo":"ENTRADA","quantidade":100,"motivo":"Estoque inicial"}` | 201. saldoApos = 100 | `04 Cardápio e Estoque / T15 Entrada de estoque do produto 1 → 201` |
| T16 | Entrada de estoque do produto 2 | `POST /unidades/{{unidadeId}}/estoque/movimentacoes` | Autenticado como ADMIN | `{"produtoId":{{produto2Id}},"tipo":"ENTRADA","quantidade":100,"motivo":"Estoque inicial"}` | 201. saldoApos = 100 | `04 Cardápio e Estoque / T16 Entrada de estoque do produto 2 → 201` |

### 05 Pedidos

Criação de pedidos por canal, idempotência, baixa de estoque, consulta e filtros, e regras de validação.

| ID | Cenário | Método e rota | Pré-condição | Entrada | Esperado | Evidência |
|---|---|---|---|---|---|---|
| T17 | Estoque do produto 2 antes dos pedidos | `GET /unidades/{{unidadeId}}/estoque/{{produto2Id}}` | Autenticado como ADMIN. Entrada de 100 unidades já registrada | — | 200. quantidade = 100 (equipe da loja consulta estoque) | `05 Pedidos / T17 Estoque do produto 2 antes dos pedidos → 200` |
| T18 | Criar pedido válido (cliente, APP) | `POST /pedidos` | Autenticado como CLIENTE. Produto 2 no cardápio da unidade com saldo | `{"canalPedido":"APP","unidadeId":{{unidadeId}},"formaPagamento":"MOCK","itens":[{"produtoId":{{produto2Id}},"quantidade":2}]}` | 201. AGUARDANDO_PAGAMENTO, canal APP, total 30 (2 x 15 de preço local), clienteId do próprio cliente | `05 Pedidos / T18 Criar pedido válido (cliente, APP) → 201` |
| T19 | Estoque baixou 2 unidades | `GET /unidades/{{unidadeId}}/estoque/{{produto2Id}}` | Autenticado como ADMIN | — | 200. quantidade = antes − 2 | `05 Pedidos / T19 Estoque baixou 2 unidades → 200` |
| T20 | Idempotência: primeira chamada | `POST /pedidos` | Autenticado como CLIENTE | cabeçalho `Idempotency-Key: idem-{{runId}}`; `{"canalPedido":"APP","unidadeId":{{unidadeId}},"formaPagamento":"MOCK","itens":[{"produtoId":{{produto2Id}},"quantidade":2}]}` | 201. Pedido criado; guarda o id | `05 Pedidos / T20 Idempotência: primeira chamada → 201` |
| T21 | Idempotência: repetição devolve o mesmo pedido | `POST /pedidos` | Autenticado como CLIENTE. Chamada anterior com a mesma Idempotency-Key | cabeçalho `Idempotency-Key: idem-{{runId}}`; `{"canalPedido":"APP","unidadeId":{{unidadeId}},"formaPagamento":"MOCK","itens":[{"produtoId":{{produto2Id}},"quantidade":2}]}` | 200. 200 (e não 201) com o mesmo id | `05 Pedidos / T21 Idempotência: repetição devolve o mesmo pedido → 200` |
| T22 | Repetição não baixou o estoque de novo | `GET /unidades/{{unidadeId}}/estoque/{{produto2Id}}` | Autenticado como ADMIN | — | 200. quantidade = antes − 4 (e não − 6) | `05 Pedidos / T22 Repetição não baixou o estoque de novo → 200` |
| T23 | Venda anônima no totem | `POST /pedidos` | Autenticado como ADMIN | `{"canalPedido":"TOTEM","unidadeId":{{unidadeId}},"formaPagamento":"MOCK","itens":[{"produtoId":{{produto2Id}},"quantidade":1}]}` | 201. canal TOTEM com clienteId nulo | `05 Pedidos / T23 Venda anônima no totem → 201` |
| T24 | Filtrar pedidos por canal (TOTEM) | `GET /pedidos` | Autenticado como ADMIN | `?canalPedido=TOTEM&limit=100` | 200. Todos os itens com canalPedido TOTEM | `05 Pedidos / T24 Filtrar pedidos por canal (TOTEM) → 200` |
| T25 | Filtrar por canal e status | `GET /pedidos` | Autenticado como ADMIN | `?canalPedido=APP&status=AGUARDANDO_PAGAMENTO&limit=100` | 200. Todos APP e AGUARDANDO_PAGAMENTO | `05 Pedidos / T25 Filtrar por canal e status → 200` |
| T26 | Pedido sem canalPedido | `POST /pedidos` | Autenticado como CLIENTE | `{"unidadeId":{{unidadeId}},"formaPagamento":"MOCK","itens":[{"produtoId":{{produto2Id}},"quantidade":1}]}` | 422. Validação: canalPedido é obrigatório | `05 Pedidos / T26 Pedido sem canalPedido → 422` |
| T27 | canalPedido inexistente | `POST /pedidos` | Autenticado como CLIENTE | `{"canalPedido":"DRIVE","unidadeId":{{unidadeId}},"formaPagamento":"MOCK","itens":[{"produtoId":{{produto2Id}},"quantidade":1}]}` | 400. Valor fora da enumeração | `05 Pedidos / T27 canalPedido inexistente → 400` |
| T28 | Produto inexistente | `POST /pedidos` | Autenticado como CLIENTE | `{"canalPedido":"APP","unidadeId":{{unidadeId}},"formaPagamento":"MOCK","itens":[{"produtoId":999999,"quantidade":1}]}` | 404. Produto 999999 não existe | `05 Pedidos / T28 Produto inexistente → 404` |
| T29 | Estoque insuficiente | `POST /pedidos` | Autenticado como CLIENTE | `{"canalPedido":"APP","unidadeId":{{unidadeId}},"formaPagamento":"MOCK","itens":[{"produtoId":{{produto2Id}},"quantidade":99}]}` | 409. Saldo menor que 99; nada é gravado | `05 Pedidos / T29 Estoque insuficiente → 409` |

### 06 Pagamento e Status

Gateway simulado (aprovado, recusado e indisponível), andamento do pedido e cancelamento com devolução de estoque.

| ID | Cenário | Método e rota | Pré-condição | Entrada | Esperado | Evidência |
|---|---|---|---|---|---|---|
| T30 | Pagamento recusado | `POST /pedidos/{{pedidoId}}/pagamentos` | Autenticado como CLIENTE. Pedido AGUARDANDO_PAGAMENTO | `{"simulacao":"RECUSAR"}` | 402. 402, status RECUSADO, mensagem coerente e pedido continua aguardando pagamento | `06 Pagamento e Status / T30 Pagamento recusado → 402` |
| T31 | Gateway indisponível (timeout) | `POST /pedidos/{{pedidoId}}/pagamentos` | Autenticado como CLIENTE | `{"simulacao":"TIMEOUT"}` | 503. 503, status ERRO e pedido continua aguardando pagamento (permite nova tentativa) | `06 Pagamento e Status / T31 Gateway indisponível (timeout) → 503` |
| T32 | Pagamento aprovado | `POST /pedidos/{{pedidoId}}/pagamentos` | Autenticado como CLIENTE | `{"simulacao":"APROVAR"}` | 201. 201, status APROVADO, pedido PAGO, payload com transactionId e valor 30 | `06 Pagamento e Status / T32 Pagamento aprovado → 201` |
| T33 | Iniciar o preparo do pedido | `PATCH /pedidos/{{pedidoId}}/status` | Autenticado como ADMIN. Pedido PAGO | `{"status":"EM_PREPARO"}` | 200. status EM_PREPARO | `06 Pagamento e Status / T33 Iniciar o preparo do pedido → 200` |
| T34 | Marcar o pedido como pronto | `PATCH /pedidos/{{pedidoId}}/status` | Autenticado como ADMIN | `{"status":"PRONTO"}` | 200. status PRONTO | `06 Pagamento e Status / T34 Marcar o pedido como pronto → 200` |
| T35 | Transição inválida (PRONTO para EM_PREPARO) | `PATCH /pedidos/{{pedidoId}}/status` | Autenticado como ADMIN | `{"status":"EM_PREPARO"}` | 409. Não se volta de etapa | `06 Pagamento e Status / T35 Transição inválida (PRONTO para EM_PREPARO) → 409` |
| T36 | Entregar o pedido | `PATCH /pedidos/{{pedidoId}}/status` | Autenticado como ADMIN | `{"status":"ENTREGUE"}` | 200. status ENTREGUE | `06 Pagamento e Status / T36 Entregar o pedido → 200` |
| T37 | Estoque do produto 1 antes do cancelamento | `GET /unidades/{{unidadeId}}/estoque/{{produtoId}}` | Autenticado como ADMIN | — | 200. Guarda o saldo | `06 Pagamento e Status / T37 Estoque do produto 1 antes do cancelamento → 200` |
| T38 | Criar pedido para cancelar | `POST /pedidos` | Autenticado como CLIENTE | `{"canalPedido":"APP","unidadeId":{{unidadeId}},"formaPagamento":"MOCK","itens":[{"produtoId":{{produtoId}},"quantidade":2}]}` | 201. AGUARDANDO_PAGAMENTO | `06 Pagamento e Status / T38 Criar pedido para cancelar → 201` |
| T39 | Pagar o pedido a cancelar | `POST /pedidos/{{pedidoCancelId}}/pagamentos` | Autenticado como CLIENTE | `{"simulacao":"APROVAR"}` | 201. Pedido PAGO | `06 Pagamento e Status / T39 Pagar o pedido a cancelar → 201` |
| T40 | Cancelar pedido pago | `POST /pedidos/{{pedidoCancelId}}/cancelamento` | Autenticado como CLIENTE | — | 200. status CANCELADO | `06 Pagamento e Status / T40 Cancelar pedido pago → 200` |
| T41 | Estoque devolvido após o cancelamento | `GET /unidades/{{unidadeId}}/estoque/{{produtoId}}` | Autenticado como ADMIN | — | 200. quantidade igual à de antes do pedido | `06 Pagamento e Status / T41 Estoque devolvido após o cancelamento → 200` |

### 07 Fidelidade e LGPD

Consentimento, pontos, resgate, cancelamento com estorno de pontos e direitos do titular (acesso, correção e anonimização).

| ID | Cenário | Método e rota | Pré-condição | Entrada | Esperado | Evidência |
|---|---|---|---|---|---|---|
| T42 | Dar consentimento ao programa | `POST /fidelidade/consentimento` | Autenticado como CLIENTE | — | 200. consentimentoFidelidade=true | `07 Fidelidade e LGPD / T42 Dar consentimento ao programa → 200` |
| T43 | Criar pedido (fidelidade 1) | `POST /pedidos` | Autenticado como CLIENTE | `{"canalPedido":"APP","unidadeId":{{unidadeId}},"formaPagamento":"MOCK","itens":[{"produtoId":{{produto2Id}},"quantidade":2}]}` | 201. Total 30 | `07 Fidelidade e LGPD / T43 Criar pedido (fidelidade 1) → 201` |
| T44 | Pagar pedido (fidelidade 1) | `POST /pedidos/{{pedidoF1}}/pagamentos` | Autenticado como CLIENTE | `{"simulacao":"APROVAR"}` | 201. Pedido PAGO; acumula 30 pontos | `07 Fidelidade e LGPD / T44 Pagar pedido (fidelidade 1) → 201` |
| T45 | Pontos acumulados | `GET /fidelidade/saldo` | Autenticado como CLIENTE | — | 200. saldo = 30 (1 ponto por real) | `07 Fidelidade e LGPD / T45 Pontos acumulados → 200` |
| T46 | Criar pedido (fidelidade 2) | `POST /pedidos` | Autenticado como CLIENTE | `{"canalPedido":"APP","unidadeId":{{unidadeId}},"formaPagamento":"MOCK","itens":[{"produtoId":{{produto2Id}},"quantidade":2}]}` | 201. Total 30 | `07 Fidelidade e LGPD / T46 Criar pedido (fidelidade 2) → 201` |
| T47 | Resgatar 10 pontos como desconto | `POST /fidelidade/resgates` | Autenticado como CLIENTE | `{"pedidoId":{{pedidoF2}},"pontos":10}` | 200. desconto 1,00, total 29 e pontosResgatados 10 | `07 Fidelidade e LGPD / T47 Resgatar 10 pontos como desconto → 200` |
| T48 | Pagar pedido com desconto | `POST /pedidos/{{pedidoF2}}/pagamentos` | Autenticado como CLIENTE | `{"simulacao":"APROVAR"}` | 201. valor cobrado 29; acumula 29 pontos | `07 Fidelidade e LGPD / T48 Pagar pedido com desconto → 201` |
| T49 | Saldo após resgate e novo acúmulo | `GET /fidelidade/saldo` | Autenticado como CLIENTE | — | 200. saldo = 30 − 10 + 29 = 49 | `07 Fidelidade e LGPD / T49 Saldo após resgate e novo acúmulo → 200` |

### 08 Auditoria

Trilha das operações sensíveis. A operação que falha não deixa registro.

| ID | Cenário | Método e rota | Pré-condição | Entrada | Esperado | Evidência |
|---|---|---|---|---|---|---|
| T50 | Contagem de PEDIDO_CRIADO antes da falha | `GET /auditoria` | Autenticado como ADMIN | `?acao=PEDIDO_CRIADO&limit=1` | 200. Guarda totalElements | `08 Auditoria / T50 Contagem de PEDIDO_CRIADO antes da falha → 200` |
| T51 | Pedido que falha por estoque | `POST /pedidos` | Autenticado como CLIENTE | `{"canalPedido":"APP","unidadeId":{{unidadeId}},"formaPagamento":"MOCK","itens":[{"produtoId":{{produto2Id}},"quantidade":99}]}` | 409. Transação desfeita | `08 Auditoria / T51 Pedido que falha por estoque → 409` |
| T52 | A falha não gerou registro de auditoria | `GET /auditoria` | Autenticado como ADMIN | `?acao=PEDIDO_CRIADO&limit=1` | 200. totalElements igual ao de antes | `08 Auditoria / T52 A falha não gerou registro de auditoria → 200` |
| T53 | Trilha contém as operações sensíveis | `GET /auditoria` | Autenticado como ADMIN. Pedidos, pagamentos, estoque, usuários e consentimento já exercitados | `?limit=100` | 200. Registros de pedido, pagamento, status, cancelamento, estoque e fidelidade, sem dado pessoal em detalhes | `08 Auditoria / T53 Trilha contém as operações sensíveis → 200` |

## 5. Registro de execução

Preencha a cada rodada completa (inclua o print do resumo do Collection Runner ou a saída do Newman no repositório).

| Data | Banco | Resultado (aprovados/total) | Responsável | Observações |
|---|---|---|---|---|
|  | limpo / não |  |  |  |

## 6. Limitações

- A versão mínima **não** cobre: escopo entre unidades e perfis internos (gerente, atendente e cozinha), revogação do consentimento, resgate sem consentimento, anonimização da conta e testes de produto inativo, indisponível ou fora do cardápio. 
- Os testes verificam o comportamento funcional. **A concorrência real** (dois pagamentos ou duas vendas simultâneas) não é exercitada pelo Postman; as proteções (bloqueios e `@Version`) estão descritas nos documentos de arquitetura.
- O gateway de pagamento é simulado: o resultado é controlado pelo campo `simulacao`.
- A criação do primeiro administrador é a única etapa fora da coleção.
- Não há testes de carga nem de desempenho em horário de pico.
