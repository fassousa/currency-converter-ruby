# Currency Converter API 💱

> 🌍 **Language:** **English** | [Português](README.pt-BR.md)

> **Senior Ruby on Rails Developer Showcase Project**
>
> A production-ready **Rails 8.1** (`8.1.4.1`) & **Ruby 3.4** (`3.4.13`, YJIT) API for real-time currency conversion with JWT authentication, Solid Cache & Solid Queue, dual-boot CI against `rails/rails` `main`, comprehensive test coverage (TDD), and cloud deployment featuring automated Scale-to-Zero orchestration.

🌐 **Live Application:** https://currency-converter-ruby.fly.dev | 📚 **Interactive API Docs:** https://currency-converter-ruby.fly.dev/api-docs | ✅ **127 specs passing** (82% coverage)

---

## 🌟 Technical Highlights & Engineering Standards

| Dimension | Architecture & Implementation | Evidence / Code |
| :--- | :--- | :--- |
| **Clean Rails 8.1 Architecture** | API-only mode on **Ruby 3.4 + YJIT**, Dual-Boot (`Gemfile.next` tracking Rails `main`), Puma, and Service Objects isolating business logic | [Gemfile](backend/Gemfile) • [Gemfile.next](backend/Gemfile.next) • [Services](backend/app/services/) |
| **Relational Database** | Managed PostgreSQL (Supabase) via Supavisor Transaction Pooler, SSL encryption, and auto-migrations on deploy | [database.yml](backend/config/database.yml) • [Schema](backend/db/schema.rb) |
| **Zero-Redis Solid Trifecta** | Database-backed **Solid Cache** (24h exchange rate caching) & **Solid Queue** with `ActiveJob::Continuable` resumable rate warming | [cache.yml](backend/config/cache.yml) • [queue.yml](backend/config/queue.yml) • [WarmExchangeRatesJob](backend/app/jobs/warm_exchange_rates_job.rb) |
| **Test-Driven Development (TDD)** | 127 RSpec examples across Rails 8.1 & `8.2.0.alpha` (~82% SimpleCov coverage) with FactoryBot & WebMock | `bundle exec rspec` • [spec/](backend/spec/) |
| **Cloud Native & DevOps** | Multi-stage Docker container (Ruby 3.4.13) deployed to **Fly.io** with automated **Scale-to-Zero** architecture | [Dockerfile](backend/Dockerfile) • [fly.toml](backend/fly.toml) |
| **Defense-in-Depth Security** | Devise JWT stateless authentication, Rails 8 controller `rate_limit` + Rack::Attack, Brakeman & Bundler Audit | [RateLimitResponder](backend/app/controllers/concerns/api/v1/rate_limit_responder.rb) • [rack_attack.rb](backend/config/initializers/rack_attack.rb) |
| **Observability & Reliability** | Rails 8.1 Structured Event Reporting (`Rails.event`) + Lograge JSON logs, dual health checks (`/up` & `/api/v1/health`), strict RuboCop | [StructuredJsonEventSubscriber](backend/app/subscribers/structured_json_event_subscriber.rb) • [.rubocop.yml](backend/.rubocop.yml) |
| **Interactive API Spec** | OpenAPI 3.0 specification with live Swagger UI allowing interactive browser testing | [Swagger UI](https://currency-converter-ruby.fly.dev/api-docs) • [swagger.yaml](backend/swagger/v1/swagger.yaml) |

---

## 🚀 Quick Start (30 seconds)

```bash
cd backend
bundle install
cp .env.example .env  # Add your CURRENCY_API_KEY from currencyapi.com
rails db:setup
rails server
```

**Test login:** `admin@example.com` / `password`  
**Try it:** Visit http://localhost:3000/api-docs for interactive API documentation

---

## 🏗️ Architecture & Technical Decisions

**Design Patterns:**
- Service Objects for business logic isolation
- Repository pattern for external API calls
- Custom error handling with proper HTTP status codes

**Performance & Background Jobs:**
- Solid Cache (PostgreSQL-backed, 24hr TTL for exchange rates, zero external Redis dependency)
- Solid Queue + recurring `WarmExchangeRatesJob` using Rails 8.1 `ActiveJob::Continuable`
- Declarative `normalizes` on `Transaction` and `User` for canonical storage & cache lookups
- Database indexes on foreign keys and search columns; N+1 query prevention (Bullet)

**Security:**
- JWT authentication (Devise + `devise-jwt`)
- Endpoint-specific Rails 8 `rate_limit` + Rack::Attack IP throttling (`RATE_LIMIT_EXCEEDED` JSON 429)
- Security scanning: Brakeman + Bundler Audit on both `Gemfile.lock` & `Gemfile.next.lock`
- HTTPS with Let's Encrypt SSL

**Quality Assurance:**
- 127 RSpec examples with FactoryBot & WebMock (verified against Rails 8.1 and Rails `main` via Dual-Boot)
- RuboCop linting with Rails best practices (0 offenses)
- ~82% line coverage (SimpleCov)
- CI/CD pipeline with Dual-Boot test matrix (`Gemfile` & `Gemfile.next`)

📖 **Deep dive:** [Architecture Decisions](ARCHITECTURE_DECISIONS.md) | [Development Guide](DEVELOPMENT.md) | [Deployment Guide](DEPLOYMENT.md)

---

## 📋 Core Features

- ✅ **10+ currencies** with real-time exchange rates ([CurrencyAPI](https://currencyapi.com))
- ✅ **JWT authentication** for secure API access
- ✅ **Transaction history** with pagination and user isolation
- ✅ **Comprehensive logging** with Lograge (JSON structured logs)
- ✅ **Health checks** for monitoring (database, cache, external API)
- ✅ **Swagger documentation** auto-generated from RSpec tests

---

## 🧪 Testing & Quality

```bash
bundle exec rspec                              # Run all tests (127 passing)
BUNDLE_GEMFILE=Gemfile.next bundle exec rspec  # Verify against Rails main (Dual-Boot)
bundle exec rubocop                            # Lint code style
bundle exec brakeman                           # Security vulnerability scan
open coverage/index.html                       # View test coverage report
```

**Test Coverage Breakdown:**
- Controllers: Request specs with authentication
- Services: Business logic unit tests
- Models: Validation and association tests
- Serializers: JSON output format tests
- Error handling: Custom exception specs

---

## 📚 Documentation

- 📖 [API Examples](backend/API_DOCUMENTATION.md) - Request/response samples
- 📖 [Architecture Decisions](ARCHITECTURE_DECISIONS.md) - Technical choices & rationale
- 📖 [Development Guide](DEVELOPMENT.md) - Local setup & Docker workflows
- 📖 [Deployment Guide](DEPLOYMENT.md) ([PT-BR](DEPLOYMENT.pt-BR.md)) - Production setup with HTTPS
- 📖 [Interactive API Docs](https://currency-converter-ruby.fly.dev/api-docs) - Swagger UI

---

## 🛠️ Tech Stack

**Backend:** Rails 8.1 (`8.1.4.1`) | Ruby 3.4 (`3.4.13` + YJIT) | PostgreSQL (Supabase) | Solid Cache & Solid Queue  
**Auth & Rate Limiting:** Devise + JWT (`devise-jwt`) | Rails 8 `rate_limit` | Rack::Attack  
**Testing & Dual-Boot:** RSpec | `Gemfile.next` (`rails/rails` `main`) | FactoryBot | SimpleCov | Shoulda Matchers  
**Quality:** RuboCop | Brakeman | Bundler Audit  
**DevOps:** Fly.io (Scale-to-Zero) | Docker | Puma | GitHub Actions  
**Observability:** `Rails.event` (`StructuredJsonEventSubscriber`) | Lograge | Health Checks  

---

## 🏛️ Engineering Philosophy & Best Practices

This microservice reflects senior-level conscious software engineering principles:

1. **Data-Driven Decisions:** Comprehensive test coverage (79%), structured performance logging, and explicit health monitoring ensure measurable reliability.
2. **Clean System Relationships:** Clear boundaries between controllers, service objects, serializers, and external API gateways foster long-term maintainability.
3. **Impact & Intent Understanding:** Thorough architectural documentation and clean git history explain *why* technical decisions were made, not just *what* code was written.
4. **Continuous Quality & Awareness:** Automated CI/CD pipelines validate linters, vulnerability scanners, and full test suites before any code touches production.

**Production-Grade Capabilities:**
- Cloud-native deployment with automated Scale-to-Zero (cost-effective and efficient)
- Automated vulnerability scanning integrated into CI/CD
- Encrypted SSL/TLS traffic termination via Fly Proxy
- Structured JSON logging (Lograge) optimized for centralized log aggregators

---

**Built with ❤️ using Ruby on Rails** | [View Live Application →](https://currency-converter-ruby.fly.dev/api-docs)
