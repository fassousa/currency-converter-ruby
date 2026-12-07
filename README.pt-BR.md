# Currency Converter API 💱

> 🌍 **Idioma:** [English](README.md) | **Português**

> **Projeto de Portfólio - Desenvolvedor Ruby on Rails Sênior**
>
> API **Rails 8.1** (`8.1.4.1`) em **Ruby 3.4** (`3.4.13`, YJIT) pronta para produção para conversão de moedas em tempo real com autenticação JWT, Solid Cache & Solid Queue, Dual-Boot em CI contra a branch `main` do Rails, cobertura abrangente de testes (TDD) e deployment em nuvem com arquitetura Scale-to-Zero automatizada.

🌐 **Aplicação Live:** https://currency-converter-ruby.fly.dev | 📚 **Docs Interativas (Swagger):** https://currency-converter-ruby.fly.dev/api-docs | ✅ **127 specs passando** (82% de cobertura)

---

## 🌟 Destaques Técnicos & Padrões de Engenharia

| Dimensão | Arquitetura & Implementação | Evidência / Código |
| :--- | :--- | :--- |
| **Arquitetura Rails 8.1 Limpa** | Modo API-only enxuto em **Ruby 3.4 + YJIT**, Dual-Boot (`Gemfile.next` rastreando `rails/rails` `main`), Puma e Service Objects | [Gemfile](backend/Gemfile) • [Gemfile.next](backend/Gemfile.next) • [Services](backend/app/services/) |
| **Banco de Dados Relacional** | PostgreSQL gerenciado (Supabase) via Transaction Pooler (Supavisor), SSL e migrações no deploy | [database.yml](backend/config/database.yml) • [Schema](backend/db/schema.rb) |
| **Trifecta Solid (Zero-Redis)** | **Solid Cache** em PostgreSQL (TTL 24h) & **Solid Queue** com `ActiveJob::Continuable` resumível para aquecimento de taxas | [cache.yml](backend/config/cache.yml) • [queue.yml](backend/config/queue.yml) • [WarmExchangeRatesJob](backend/app/jobs/warm_exchange_rates_job.rb) |
| **Test-Driven Development (TDD)** | 127 specs RSpec validadas em Rails 8.1 e `8.2.0.alpha` (~82% de cobertura SimpleCov) com FactoryBot & WebMock | `bundle exec rspec` • [spec/](backend/spec/) |
| **Cloud Native & DevOps** | Container Docker multi-stage (Ruby 3.4.13) implantado no **Fly.io** com orquestração **Scale-to-Zero** (custo zero ocioso) | [Dockerfile](backend/Dockerfile) • [fly.toml](backend/fly.toml) |
| **Segurança em Camadas** | Autenticação stateless JWT (Devise), `rate_limit` nativo do Rails 8 + Rack::Attack, Brakeman e Bundler Audit | [RateLimitResponder](backend/app/controllers/concerns/api/v1/rate_limit_responder.rb) • [rack_attack.rb](backend/config/initializers/rack_attack.rb) |
| **Observabilidade & Confiabilidade** | Structured Event Reporting (`Rails.event`) + Lograge JSON, sondas `/up` e `/api/v1/health`, RuboCop rigoroso | [StructuredJsonEventSubscriber](backend/app/subscribers/structured_json_event_subscriber.rb) • [.rubocop.yml](backend/.rubocop.yml) |
| **Documentação Interativa** | Especificação OpenAPI 3.0 com Swagger UI ao vivo para testes diretos pelo navegador | [Swagger UI](https://currency-converter-ruby.fly.dev/api-docs) • [swagger.yaml](backend/swagger/v1/swagger.yaml) |

---

## 🚀 Início Rápido (30 segundos)

```bash
cd backend
bundle install
cp .env.example .env  # Adicione sua CURRENCY_API_KEY do currencyapi.com
rails db:setup
rails server
```

**Login de teste:** `admin@example.com` / `password`  
**Experimente:** Visite http://localhost:3000/api-docs para documentação interativa da API

---

## 🏗️ Arquitetura & Decisões Técnicas

**Padrões de Design:**
- Service Objects para isolamento de lógica de negócio
- Padrão Repository para chamadas de API externas
- Tratamento de erros customizado com códigos HTTP apropriados

**Performance & Jobs em Background:**
- Solid Cache em PostgreSQL (TTL de 24h para taxas de câmbio, sem dependência de Redis)
- Solid Queue + job recorrente `WarmExchangeRatesJob` com `ActiveJob::Continuable` (retomável entre deploys)
- `normalizes` declarativo em `Transaction` e `User` para armazenamento canônico e chaves de cache consistentes
- Índices em chaves estrangeiras e colunas de busca; prevenção de N+1 queries (Bullet)

**Segurança:**
- Autenticação JWT (Devise + `devise-jwt`)
- `rate_limit` nativo do Rails 8 por endpoint + Rack::Attack por IP (JSON 429 com `RATE_LIMIT_EXCEEDED`)
- Scans de segurança: Brakeman + Bundler Audit em `Gemfile.lock` e `Gemfile.next.lock`
- HTTPS com certificado SSL Let's Encrypt

**Garantia de Qualidade:**
- 127 testes RSpec com FactoryBot & WebMock (verificados em Rails 8.1 e Rails `main` via Dual-Boot)
- Linting RuboCop com melhores práticas Rails (0 ofensas)
- ~82% de cobertura de código (SimpleCov)
- Pipeline CI/CD com matriz Dual-Boot (`Gemfile` e `Gemfile.next`)

📖 **Aprofunde-se:** [Decisões de Arquitetura](ARCHITECTURE_DECISIONS.md) | [Guia de Desenvolvimento](DEVELOPMENT.md) | [Guia de Deployment](DEPLOYMENT.pt-BR.md)

---

## 📋 Funcionalidades Principais

- ✅ **10+ moedas** com taxas de câmbio em tempo real ([CurrencyAPI](https://currencyapi.com))
- ✅ **Autenticação JWT** para acesso seguro à API
- ✅ **Histórico de transações** com paginação e isolamento por usuário
- ✅ **Logging abrangente** com Lograge (logs JSON estruturados)
- ✅ **Health checks** para monitoramento (banco de dados, cache, API externa)
- ✅ **Documentação Swagger** auto-gerada a partir dos testes RSpec

---

## 🧪 Testes & Qualidade

```bash
bundle exec rspec                              # Executar todos os testes (127 passando)
BUNDLE_GEMFILE=Gemfile.next bundle exec rspec  # Validar contra Rails main (Dual-Boot)
bundle exec rubocop                            # Lint de estilo de código
bundle exec brakeman                           # Scan de vulnerabilidades de segurança
open coverage/index.html                       # Ver relatório de cobertura de testes
```

**Detalhamento da Cobertura de Testes:**
- Controllers: Request specs com autenticação
- Services: Testes unitários de lógica de negócio
- Models: Testes de validação e associação
- Serializers: Testes de formato de saída JSON
- Tratamento de erros: Specs de exceções customizadas

---

## 📚 Documentação

- 📖 [Exemplos de API](API_EXAMPLES.md) - Exemplos de requisição/resposta
- 📖 [Decisões de Arquitetura](ARCHITECTURE_DECISIONS.md) - Escolhas técnicas & justificativas
- 📖 [Guia de Desenvolvimento](DEVELOPMENT.md) - Setup local & workflows Docker
- 📖 [Guia de Deployment](DEPLOYMENT.pt-BR.md) ([EN](DEPLOYMENT.md)) - Setup de produção com HTTPS
- 📖 [Docs API Interativas](https://currency-converter-ruby.fly.dev/api-docs) - Swagger UI

---

## 🛠️ Stack Tecnológica

**Backend:** Rails 8.1 (`8.1.4.1`) | Ruby 3.4 (`3.4.13` + YJIT) | PostgreSQL (Supabase) | Solid Cache & Solid Queue  
**Auth & Rate Limiting:** Devise + JWT (`devise-jwt`) | Rails 8 `rate_limit` | Rack::Attack  
**Testes & Dual-Boot:** RSpec | `Gemfile.next` (`rails/rails` `main`) | FactoryBot | SimpleCov | Shoulda Matchers  
**Qualidade:** RuboCop | Brakeman | Bundler Audit  
**DevOps:** Fly.io (Scale-to-Zero) | Docker | Puma | GitHub Actions  
**Observabilidade:** `Rails.event` (`StructuredJsonEventSubscriber`) | Lograge | Health Checks  

---

## 🏛️ Filosofia de Engenharia & Boas Práticas

Este microsserviço reflete princípios de Engenharia de Software Consciente aplicados em nível sênior:

1. **Decisões Orientadas a Dados:** Cobertura de testes de 79%, logs estruturados de performance e monitoramento de saúde garantem confiabilidade mensurável.
2. **Relações Claras entre Módulos:** Fronteiras bem delimitadas entre controllers, services, serializers e gateways externos garantem facilidade de manutenção.
3. **Compreensão de Impacto e Intenção:** Documentação arquitetural profunda e histórico de commits limpo explicam o *porquê* das escolhas, não apenas o *o quê*.
4. **Qualidade Contínua:** Pipelines de CI/CD validam linters, scanners de vulnerabilidades e testes automatizados antes de qualquer deploy.

**Funcionalidades de Nível de Produção:**
- Deploy cloud-native com Scale-to-Zero automatizado (otimização de recursos e custo zero ocioso)
- Scans de segurança automatizados integrados ao CI/CD
- Tráfego criptografado com terminação SSL/TLS via Fly Proxy
- Logging estruturado em JSON (Lograge) ideal para agregadores de telemetria modernos

---

**Desenvolvido com ❤️ usando Ruby on Rails** | [Ver Aplicação Live →](https://currency-converter-ruby.fly.dev/api-docs)
