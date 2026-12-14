# Deployment Guide

> 🌍 **Language:** **English** | [Português](DEPLOYMENT.pt-BR.md)

The Currency Converter API is deployed to **Fly.io** with automated scale-to-zero and connected to **Supabase PostgreSQL**. This guide covers the production configuration, health checks, secrets and the most common failure modes.

## Live environment

- **URL:** https://currency-converter-ruby.fly.dev
- **API docs:** https://currency-converter-ruby.fly.dev/api-docs
- **Platform:** Fly.io (region `gru` — São Paulo), Fly Machines with scale-to-zero
- **App:** `currency-converter-ruby`
- **Database:** Supabase PostgreSQL (pooler port 6543 or session port 5432)
- **Cache/Jobs:** Solid Cache + Solid Queue (PostgreSQL-backed; no Redis required in production)
- **TLS:** Fly Proxy (automatic)

## Health checks: liveness vs readiness

There are **two different checks**; do not confuse them:

| Endpoint | Purpose | Depends on | Used by |
|---|---|---|---|
| `GET /up` | **Liveness** — Rails booted | Nothing external | Fly HTTP check (`backend/fly.toml`) |
| `GET /api/v1/health` | **Readiness** — DB, cache and external API | Supabase + `CURRENCY_API_KEY` | CI and external monitoring |

### `/up` — liveness

```bash
curl -i https://currency-converter-ruby.fly.dev/up
# HTTP/2 200
# <!DOCTYPE html><html><body style="background-color: green"></body></html>
```

`fly.toml` intentionally points Fly's HTTP check **only at `/up`**. Fly restarts machines whose checks fail; if it checked `/api/v1/health`, a Supabase outage or a missing API key would mark every machine unhealthy and cause a restart loop. A dependency outage must not restart the app.

### `/api/v1/health` — readiness

```bash
curl -sS -H 'Accept: application/json' \
  https://currency-converter-ruby.fly.dev/api/v1/health | jq
```

The endpoint is public and does **not** require authentication, and no longer depends on the `Accept` header (use the header anyway for clients/monitoring). It returns:

- **200** with `status: "healthy"` **only when all three are true:**
  - `services.database.status == "up"`
  - `services.cache.status == "up"`
  - `services.external_api.status == "configured"`
- **503** with `status: "unhealthy"` when any of those is not true.

Healthy example:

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

Unhealthy example (HTTP 503):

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

**No secrets in the response.** Raw connection errors are logged server-side (`fly logs`) and the response only carries a generic message. Treat `services` as the readiness signal; do not grep only for the word `healthy`.

### CI health check

The GitHub Actions deploy job validates the JSON, not a substring:

```bash
curl -sS -H 'Accept: application/json' .../api/v1/health
# jq checks: .status == "healthy" AND
#   .services.database.status == "up" AND
#   .services.cache.status == "up" AND
#   .services.external_api.status == "configured"
```

## Automated deployment

Production deploys on every push to `main` (`.github/workflows/ci-cd.yml`):

1. **Test & lint** — RSpec, RuboCop, Brakeman
2. **Security** — Bundler Audit
3. **Deploy** — `flyctl deploy --remote-only` (GitHub secret `FLY_API_TOKEN`)
4. **Readiness check** — validates HTTP 200 + the three service fields above

Fly runs `./bin/rails db:prepare` as the release command (`backend/fly.toml`). If the database is unreachable, **the deploy should fail**; do not bypass that by disabling the release command. `SKIP_DB_PREPARE=true` only skips the entrypoint's `db:prepare` on boot; it does not replace the release command.

## Manual deployment

```bash
fly auth login
fly status -a currency-converter-ruby
fly logs -a currency-converter-ruby
fly secrets list -a currency-converter-ruby
cd backend
fly deploy -a currency-converter-ruby
```

If the release command fails because the database is down, fix `DATABASE_URL` first (see below). After the database is reachable, run migrations manually if needed:

```bash
fly ssh console -a currency-converter-ruby -C './bin/rails db:prepare'
```

## Environment and secrets

Set production secrets with `fly secrets set` (never commit them):

```bash
fly secrets set -a currency-converter-ruby \
  'DATABASE_URL=postgresql://postgres.<PROJECT_REF>:<URL_ENCODED_PASSWORD>@aws-0-sa-east-1.pooler.supabase.com:6543/postgres?sslmode=require' \
  'CURRENCY_API_KEY=<your_currencyapi_key>' \
  'DEVISE_JWT_SECRET_KEY=<random_secret>' \
  'SECRET_KEY_BASE=<random_secret>'
```

- `DATABASE_URL` — Supabase connection string. For the **transaction pooler** use port `6543` and username `postgres.<project-ref>`; for a session/direct connection use port `5432`. URL-encode special characters in the password. The project ref must match the Supabase project that is actually active.
- `CURRENCY_API_KEY` — key from https://currencyapi.com/. Missing → `/api/v1/health` returns 503 with `external_api.status=not_configured`; currency endpoints cannot fetch rates.
- `DEVISE_JWT_SECRET_KEY`, `SECRET_KEY_BASE` — required for auth/session signing; generate with `SecureRandom.hex(64)`.
- `REDIS_URL` is **not** required in production; Solid Cache/Solid Queue use PostgreSQL. Local development can use Redis or memory store.

After changing secrets, deploy/restart so the app picks them up:

```bash
fly deploy -a currency-converter-ruby
# or: fly apps restart currency-converter-ruby
```

## Troubleshooting

### `tenant/user postgres.<ref> not found` / `sign_in` returns 500

Symptom in `/api/v1/health` (with `Accept: application/json`) or `fly logs`:

```
FATAL: (ENOTFOUND) tenant/user postgres.<ref> not found
```

The app is up, but Supabase/PostgREST cannot find that tenant. Usual causes:

1. The Supabase project is **paused or deleted**; the project host may not resolve. Check the Supabase dashboard and the project ref.
2. `DATABASE_URL` points to an **old project/ref** or a username/port that does not match the pooler.
3. The password is not URL-encoded, or the username is not `postgres.<project-ref>` for the pooler.

Fix:

1. Confirm the active project in Supabase and copy the **Connection Pooler** (transaction, port `6543`) or session string from **Connect**.
2. Update the secret with the correct username, host, port and URL-encoded password.
3. Redeploy; if the release command fails, fix the database first and run `db:prepare` manually.
4. Verify:

```bash
curl -sS -H 'Accept: application/json' \
  https://currency-converter-ruby.fly.dev/api/v1/health | jq
# database.status must be "up"; POST /api/v1/auth/sign_in should no longer be 500
```

### `external_api.status = not_configured`

`CURRENCY_API_KEY` is missing in Fly secrets. Set it with `fly secrets set` and redeploy.

### `415 Unsupported Media Type` on `/api/v1/health`

Old clients/monitoring did not send `Accept: application/json`. The health endpoint no longer depends on content negotiation; use the header anyway. If you see 415 on other API routes, send `Accept: application/json` (and `Content-Type: application/json` for POST/PUT/PATCH).

### Fly says the app is up, but API calls fail

`/up` only proves Rails booted. Check readiness (`/api/v1/health`) and `fly logs`. A green Fly machine does not mean the database or external API is healthy.

### Deploy succeeded but the database is empty / migrations did not run

Check the release command in `fly logs`. Remember `SKIP_DB_PREPARE=true` only applies to the container entrypoint, not to Fly's release command. If needed:

```bash
fly ssh console -a currency-converter-ruby -C './bin/rails db:prepare'
```

## CI/CD pipeline

- `.github/workflows/ci-cd.yml` runs RSpec, RuboCop, Brakeman and Bundler Audit.
- Deploy uses `flyctl deploy --remote-only` with `FLY_API_TOKEN`.
- The post-deploy job validates `status`, `services.database.status`, `services.cache.status` and `services.external_api.status`; it fails on unhealthy.
- Health checks use `curl` + `jq` (no `grep "healthy"`).

## Security

- Rate limiting (Rails 8 `rate_limit` + Rack::Attack)
- CORS configured; security headers; Brakeman + Bundler Audit
- HTTPS via Fly Proxy; HSTS enabled
- Secrets only in Fly secrets; health responses do not expose raw connection errors
