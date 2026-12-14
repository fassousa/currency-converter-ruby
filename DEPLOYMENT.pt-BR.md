# Guia de Implantação

> 🌍 **Language:** [English](DEPLOYMENT.md) | **Português**

A API Currency Converter está implantada no **Fly.io** com scale-to-zero automatizado e conectada ao **Supabase PostgreSQL**. Este guia cobre a configuração de produção, health checks, secrets e as falhas mais comuns.

## Ambiente de produção

- **URL:** https://currency-converter-ruby.fly.dev
- **Docs API:** https://currency-converter-ruby.fly.dev/api-docs
- **Plataforma:** Fly.io (região `gru` — São Paulo), Fly Machines com scale-to-zero
- **App:** `currency-converter-ruby`
- **Banco:** Supabase PostgreSQL (pooler porta 6543 ou session porta 5432)
- **Cache/Jobs:** Solid Cache + Solid Queue (PostgreSQL; sem Redis em produção)
- **TLS:** Fly Proxy (automático)

## Health checks: liveness vs readiness

São **dois checks diferentes**; não confunda:

| Endpoint | Para que serve | Depende de | Usado por |
|---|---|---|---|
| `GET /up` | **Liveness** — Rails subiu | Nada externo | Check HTTP do Fly (`backend/fly.toml`) |
| `GET /api/v1/health` | **Readiness** — DB, cache e API externa | Supabase + `CURRENCY_API_KEY` | CI e monitoramento externo |

### `/up` — liveness

```bash
curl -i https://currency-converter-ruby.fly.dev/up
# HTTP/2 200
# <!DOCTYPE html><html><body style="background-color: green"></body></html>
```

O `fly.toml` aponta o check do Fly **somente para `/up`**. O Fly reinicia máquinas cujo check falha; se apontasse para `/api/v1/health`, uma queda do Supabase ou uma API key ausente marcaria todas as máquinas como unhealthy e causaria restart loop. Dependência externa fora não deve reiniciar a aplicação.

### `/api/v1/health` — readiness

```bash
curl -sS -H 'Accept: application/json' \
  https://currency-converter-ruby.fly.dev/api/v1/health | jq
```

O endpoint é público, não exige autenticação e não depende mais do header `Accept` (use o header mesmo assim em clientes/monitoramento). Retorna:

- **200** com `status: "healthy"` **somente se os três estiverem OK:**
  - `services.database.status == "up"`
  - `services.cache.status == "up"`
  - `services.external_api.status == "configured"`
- **503** com `status: "unhealthy"` se qualquer um deles estiver fora.

Exemplo saudável:

```json
{
  "status": "healthy",
  "timestamp": "2026-12-14T20:43:41Z",
  "version": "1.0.0",
  "environment": "production",
  "services": {
    "database": {"status": "up", "message": "Database is accessible"},
    "cache": {"status": "up", "message": "Cache is accessible"},
    "external_api": {"status": "configured", "message": "API key is configured"}
  }
}
```

Exemplo unhealthy (HTTP 503):

```json
{
  "status": "unhealthy",
  "services": {
    "database": {"status": "down", "message": "Database is not accessible"},
    "cache": {"status": "up", "message": "Cache is accessible"},
    "external_api": {"status": "not_configured", "message": "API key is missing"}
  }
}
```

**Sem segredos na resposta.** Erros brutos de conexão ficam no log do servidor (`fly logs`) e a resposta traz apenas mensagem genérica. Use `services` como sinal de readiness; não faça `grep` apenas da palavra `healthy`.

### Health check no CI

O job de deploy no GitHub Actions valida o JSON, não uma substring:

```bash
curl -sS -H 'Accept: application/json' .../api/v1/health
# jq verifica: .status == "healthy" E
#   .services.database.status == "up" E
#   .services.cache.status == "up" E
#   .services.external_api.status == "configured"
```

## Implantação automática

Produção é implantada a cada push em `main` (`.github/workflows/ci-cd.yml`):

1. **Testes e lint** — RSpec, RuboCop, Brakeman
2. **Segurança** — Bundler Audit
3. **Deploy** — `flyctl deploy --remote-only` (secret `FLY_API_TOKEN`)
4. **Readiness** — valida HTTP 200 + os três campos de serviço acima

O Fly executa `./bin/rails db:prepare` como release command (`backend/fly.toml`). Se o banco estiver inacessível, **o deploy deve falhar**; não desative o release command para contornar. `SKIP_DB_PREPARE=true` só evita o `db:prepare` do entrypoint no boot; não substitui o release command.

## Implantação manual

```bash
fly auth login
fly status -a currency-converter-ruby
fly logs -a currency-converter-ruby
fly secrets list -a currency-converter-ruby
cd backend
fly deploy -a currency-converter-ruby
```

Se o release command falhar por causa do banco, corrija o `DATABASE_URL` primeiro (abaixo). Depois, rode migrações manualmente se precisar:

```bash
fly ssh console -a currency-converter-ruby -C './bin/rails db:prepare'
```

## Ambiente e secrets

Defina secrets de produção com `fly secrets set` (nunca commit):

```bash
fly secrets set -a currency-converter-ruby \
  'DATABASE_URL=postgresql://postgres.<PROJECT_REF>:<URL_ENCODED_PASSWORD>@aws-0-sa-east-1.pooler.supabase.com:6543/postgres?sslmode=require' \
  'CURRENCY_API_KEY=<your_currencyapi_key>' \
  'DEVISE_JWT_SECRET_KEY=<random_secret>' \
  'SECRET_KEY_BASE=<random_secret>'
```

- `DATABASE_URL` — string do Supabase. No **transaction pooler**, porta `6543` e usuário `postgres.<project-ref>`; em session/direct, porta `5432`. Faça URL-encode de caracteres especiais da senha. O project ref precisa ser do projeto Supabase realmente ativo.
- `CURRENCY_API_KEY` — chave do https://currencyapi.com/. Ausente → `/api/v1/health` retorna 503 com `external_api.status=not_configured`; os endpoints de conversão não conseguem buscar cotações.
- `DEVISE_JWT_SECRET_KEY`, `SECRET_KEY_BASE` — necessários para assinatura de auth/sessão; gere com `SecureRandom.hex(64)`.
- `REDIS_URL` **não** é necessário em produção; Solid Cache/Solid Queue usam PostgreSQL. Desenvolvimento local pode usar Redis ou memory store.

Depois de mudar secrets, faça deploy/restart para a app pegar os valores:

```bash
fly deploy -a currency-converter-ruby
# ou: fly apps restart currency-converter-ruby
```

## Troubleshooting

### `tenant/user postgres.<ref> not found` / `sign_in` retorna 500

Sintoma no `/api/v1/health` (com `Accept: application/json`) ou no `fly logs`:

```
FATAL: (ENOTFOUND) tenant/user postgres.<ref> not found
```

A app está no ar, mas o Supabase/PostgREST não acha o tenant. Causas comuns:

1. O projeto Supabase está **pausado ou foi deletado**; o host do projeto pode não resolver. Confira o dashboard e o project ref.
2. `DATABASE_URL` aponta para um **projeto/ref antigo** ou usuário/porta que não batem com o pooler.
3. Senha sem URL-encode ou usuário diferente de `postgres.<project-ref>` no pooler.

Correção:

1. Confirme o projeto ativo no Supabase e copie a string de **Connection Pooler** (transaction, porta `6543`) ou session em **Connect**.
2. Atualize o secret com usuário, host, porta e senha URL-encoded corretos.
3. Redeploy; se o release command falhar, corrija o banco primeiro e rode `db:prepare` manualmente.
4. Verifique:

```bash
curl -sS -H 'Accept: application/json' \
  https://currency-converter-ruby.fly.dev/api/v1/health | jq
# database.status precisa ser "up"; POST /api/v1/auth/sign_in não deve mais dar 500
```

### `external_api.status = not_configured`

`CURRENCY_API_KEY` está ausente nos secrets do Fly. Configure com `fly secrets set` e redeploy.

### `415 Unsupported Media Type` no `/api/v1/health`

Clientes/monitoramento antigos não enviavam `Accept: application/json`. O health não depende mais de content negotiation; use o header mesmo assim. Se o 415 aparecer em outras rotas, envie `Accept: application/json` (e `Content-Type: application/json` em POST/PUT/PATCH).

### O Fly diz que está up, mas chamadas à API falham

`/up` só prova que o Rails subiu. Verifique readiness (`/api/v1/health`) e `fly logs`. Máquina verde no Fly não significa banco ou API externa saudáveis.

### Deploy passou, mas o banco está vazio / migrações não rodaram

Confira o release command no `fly logs`. Lembre: `SKIP_DB_PREPARE=true` só vale para o entrypoint do container, não para o release command do Fly. Se precisar:

```bash
fly ssh console -a currency-converter-ruby -C './bin/rails db:prepare'
```

## Pipeline CI/CD

- `.github/workflows/ci-cd.yml` roda RSpec, RuboCop, Brakeman e Bundler Audit.
- Deploy usa `flyctl deploy --remote-only` com `FLY_API_TOKEN`.
- O job pós-deploy valida `status`, `services.database.status`, `services.cache.status` e `services.external_api.status`; falha se unhealthy.
- O health check usa `curl` + `jq` (sem `grep "healthy"`).

## Segurança

- Rate limiting (Rails 8 `rate_limit` + Rack::Attack)
- CORS configurado; security headers; Brakeman + Bundler Audit
- HTTPS via Fly Proxy; HSTS habilitado
- Secrets só no Fly secrets; health não expõe erros brutos de conexão
