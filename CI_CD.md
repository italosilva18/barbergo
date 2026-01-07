# BarberGo - CI/CD Pipeline Documentation

Este documento descreve a configuracao completa de CI/CD (Continuous Integration / Continuous Deployment) do projeto BarberGo.

## Visao Geral

O pipeline de CI/CD do BarberGo e composto por:

- **CI Pipeline** (`.github/workflows/ci.yml`): Validacao automatica em cada push/PR
- **CD Pipeline** (`.github/workflows/cd.yml`): Deploy automatico em releases
- **Dependabot** (`.github/dependabot.yml`): Atualizacao automatica de dependencias
- **Makefile**: Comandos utilitarios para desenvolvimento local

---

## CI Pipeline (Continuous Integration)

### Triggers

O CI e executado automaticamente em:
- Push para branches `main` e `develop`
- Pull Requests para branches `main` e `develop`

### Jobs

#### 1. Backend (Go)

```yaml
Job: backend
Runner: ubuntu-latest
```

**Steps:**
1. Checkout do codigo
2. Setup Go 1.24
3. Download de dependencias
4. Verificacao de dependencias (`go mod verify`)
5. Lint com golangci-lint
6. Scan de seguranca com gosec
7. Testes unitarios com cobertura
8. Build do binario
9. Upload de artefatos

#### 2. Frontend (Flutter)

```yaml
Job: frontend
Runner: ubuntu-latest
```

**Steps:**
1. Checkout do codigo
2. Setup Flutter 3.27.0
3. Download de dependencias
4. Analise estatica (`flutter analyze`)
5. Verificacao de formatacao
6. Testes (quando existirem)
7. Build web
8. Build APK (opcional)
9. Upload de artefatos

#### 3. Docker Build

```yaml
Job: docker-build
Runner: ubuntu-latest
Depends: backend, frontend
```

**Steps:**
1. Build da imagem API
2. Build da imagem Frontend
3. Validacao do docker-compose

#### 4. Integration Tests

```yaml
Job: integration-tests
Runner: ubuntu-latest
Depends: docker-build
Condition: Pull Requests only
```

**Steps:**
1. Start dos servicos via docker-compose
2. Health check dos endpoints
3. Cleanup

---

## CD Pipeline (Continuous Deployment)

### Triggers

O CD e executado em:
- Push de tags no formato `v*` (ex: `v1.0.0`, `v1.0.0-rc1`)
- Dispatch manual via GitHub Actions UI

### Jobs

#### 1. Build and Push Images

Constroi e publica imagens Docker para:
- **GitHub Container Registry (GHCR)**: `ghcr.io/seu-usuario/barbergo-api`
- **Docker Hub** (opcional): `docker.io/seu-usuario/barbergo-api`

**Tags geradas:**
- `v1.0.0` (versao completa)
- `v1.0` (major.minor)
- `v1` (major)
- `abc1234` (SHA do commit)
- `latest` (branch main)

#### 2. Create Release

Cria uma GitHub Release automaticamente com:
- Changelog gerado automaticamente
- Instrucoes de pull das imagens Docker
- Marcacao de pre-release para tags `-rc`, `-beta`, `-alpha`

#### 3. Deploy to Staging

**Trigger:**
- Tags com sufixo `-rc` (Release Candidate)
- Dispatch manual com `environment=staging`

#### 4. Deploy to Production

**Trigger:**
- Tags de versao final (sem sufixos)
- Dispatch manual com `environment=production`

---

## Secrets Necessarias

Configure as seguintes secrets no repositorio GitHub:

### Obrigatorias

| Secret | Descricao |
|--------|-----------|
| `GITHUB_TOKEN` | Automatico - usado para GHCR |

### Docker Hub (Opcional)

| Secret | Descricao |
|--------|-----------|
| `DOCKERHUB_USERNAME` | Usuario do Docker Hub |
| `DOCKERHUB_TOKEN` | Access Token do Docker Hub |

### Deploy (Opcional)

| Secret | Descricao |
|--------|-----------|
| `STAGING_HOST` | Host do servidor de staging |
| `STAGING_USER` | Usuario SSH do staging |
| `STAGING_URL` | URL do ambiente de staging |
| `PRODUCTION_HOST` | Host do servidor de producao |
| `PRODUCTION_USER` | Usuario SSH de producao |
| `PRODUCTION_URL` | URL do ambiente de producao |
| `API_BASE_URL` | URL base da API |
| `SLACK_WEBHOOK_URL` | Webhook para notificacoes Slack |

---

## Makefile Commands

### Build

```bash
# Build completo (API + App)
make build

# Build somente API
make build-api

# Build somente App (web)
make build-app

# Build APK Android
make build-apk
```

### Testes

```bash
# Todos os testes
make test

# Somente API
make test-api

# Somente App
make test-app

# Com cobertura
make test-coverage
```

### Lint

```bash
# Lint completo
make lint

# Somente API
make lint-api

# Somente App
make lint-app

# Formatar codigo
make format
```

### Docker

```bash
# Build images
make docker-build

# Build sem cache
make docker-build-fresh

# Iniciar containers
make docker-up

# Parar containers
make docker-down

# Ver logs
make docker-logs

# Reiniciar
make docker-restart

# Status
make docker-status

# Limpar (remove volumes)
make docker-clean

# Rebuild completo
make docker-rebuild
```

### Desenvolvimento

```bash
# Instalar dependencias
make install

# Ambiente dev (Docker)
make dev

# API em modo dev (local)
make dev-api

# App em modo dev (Chrome)
make dev-app

# Limpar builds
make clean
```

### Release

```bash
# Preparar release (lint + test + build)
make release

# Criar tag
make tag v=1.0.0

# Publicar tag
make push-tag v=1.0.0
```

### Utilitarios

```bash
# Verificar pre-requisitos
make check

# Health check dos servicos
make health

# Ajuda
make help
```

---

## Workflow de Release

### 1. Preparar Release

```bash
# Rodar verificacoes
make release

# Criar tag de release candidate
make tag v=1.0.0-rc1
git push origin v1.0.0-rc1
```

### 2. Validar em Staging

O CD ira automaticamente:
1. Build das imagens Docker
2. Push para registries
3. Deploy para staging (se configurado)

### 3. Publicar Release Final

```bash
# Apos validacao, criar tag final
make tag v=1.0.0
git push origin v1.0.0
```

O CD ira:
1. Build das imagens Docker
2. Push para registries
3. Criar GitHub Release
4. Deploy para producao (se configurado)

---

## Dependabot

O Dependabot esta configurado para atualizar automaticamente:

| Ecosistema | Diretorio | Frequencia |
|------------|-----------|------------|
| Go (gomod) | `/api` | Semanal (Segunda) |
| Flutter (pub) | `/app` | Semanal (Segunda) |
| GitHub Actions | `/` | Semanal (Segunda) |
| Docker | `/api`, `/app` | Semanal (Terca) |

### Agrupamento de PRs

- **Minor/Patch**: Agrupados em um unico PR
- **Major**: PRs individuais para revisao

---

## Troubleshooting

### CI Falhou no Lint

```bash
# Verificar localmente
make lint

# Corrigir formatacao
make format
```

### Docker Build Falhou

```bash
# Verificar docker-compose
docker compose config

# Build sem cache
make docker-build-fresh

# Ver logs
make docker-logs
```

### Testes Falhando

```bash
# Rodar testes localmente
make test

# Ver cobertura
make test-coverage
```

### Deploy Falhou

1. Verificar secrets configuradas
2. Verificar conectividade com servidor
3. Verificar logs do GitHub Actions

---

## Arquitetura do Pipeline

```
Push/PR para main/develop
         |
         v
    +----+----+
    |   CI    |
    +---------+
         |
    +----+----+----+
    |    |    |    |
    v    v    v    v
Backend  Frontend  Docker  Integration
  Go     Flutter   Build   Tests (PR only)
    |    |    |    |
    +----+----+----+
         |
         v
    All Passed?
         |
    +----+----+
    |  Yes    |  No -> Block merge
    +---------+
         |
         v
    Merge to main
         |
         v
Push tag v1.0.0
         |
         v
    +----+----+
    |   CD    |
    +---------+
         |
    +----+----+
    |    |    |
    v    v    v
  Build  Push  Release
  Images  to   Notes
         GHCR
         |
    +----+----+
    |         |
    v         v
 Staging   Production
 (rc tags)  (final tags)
```

---

## Contato e Suporte

Para duvidas ou problemas com o pipeline:
1. Abra uma issue no repositorio
2. Verifique os logs do GitHub Actions
3. Consulte a documentacao do GitHub Actions
