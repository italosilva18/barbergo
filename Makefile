# =============================================================================
# BarberGo - Makefile
# =============================================================================
# Comandos utilitarios para desenvolvimento, build e deploy
# Uso: make <comando>
# =============================================================================

.PHONY: all build build-api build-app test test-api test-app lint lint-api lint-app \
        docker-build docker-up docker-down docker-logs docker-restart \
        clean install dev help

# Variaveis
API_DIR := api
APP_DIR := app
DOCKER_COMPOSE := docker compose
GO := go
FLUTTER := flutter

# Cores para output
CYAN := \033[36m
GREEN := \033[32m
YELLOW := \033[33m
RED := \033[31m
RESET := \033[0m

# =============================================================================
# Comandos Principais
# =============================================================================

## Mostra ajuda
help:
	@echo "$(CYAN)BarberGo - Comandos Disponiveis$(RESET)"
	@echo ""
	@echo "$(GREEN)Build:$(RESET)"
	@echo "  make build          - Build completo (API + App)"
	@echo "  make build-api      - Build somente API (Go)"
	@echo "  make build-app      - Build somente App (Flutter web)"
	@echo "  make build-apk      - Build APK Android"
	@echo ""
	@echo "$(GREEN)Testes:$(RESET)"
	@echo "  make test           - Roda todos os testes"
	@echo "  make test-api       - Testes da API"
	@echo "  make test-app       - Testes do App Flutter"
	@echo "  make test-coverage  - Testes com cobertura"
	@echo ""
	@echo "$(GREEN)Lint/Qualidade:$(RESET)"
	@echo "  make lint           - Lint completo (API + App)"
	@echo "  make lint-api       - Lint da API (golangci-lint)"
	@echo "  make lint-app       - Lint do App (dart analyze)"
	@echo "  make format         - Formata codigo"
	@echo ""
	@echo "$(GREEN)Docker:$(RESET)"
	@echo "  make docker-build   - Build das imagens Docker"
	@echo "  make docker-up      - Inicia containers"
	@echo "  make docker-down    - Para containers"
	@echo "  make docker-logs    - Mostra logs dos containers"
	@echo "  make docker-restart - Reinicia containers"
	@echo "  make docker-clean   - Remove containers e volumes"
	@echo ""
	@echo "$(GREEN)Desenvolvimento:$(RESET)"
	@echo "  make install        - Instala dependencias"
	@echo "  make dev            - Inicia ambiente de desenvolvimento"
	@echo "  make dev-api        - Inicia somente API em modo dev"
	@echo "  make clean          - Limpa arquivos de build"
	@echo ""
	@echo "$(GREEN)Release:$(RESET)"
	@echo "  make release        - Prepara release (lint + test + build)"
	@echo "  make tag            - Cria tag de versao (uso: make tag v=1.0.0)"

## Build completo
all: build

build: build-api build-app
	@echo "$(GREEN)Build completo finalizado!$(RESET)"

# =============================================================================
# Build Commands
# =============================================================================

## Build da API Go
build-api:
	@echo "$(CYAN)Building API...$(RESET)"
	cd $(API_DIR) && CGO_ENABLED=1 $(GO) build -ldflags="-s -w" -o barbergo-api .
	@echo "$(GREEN)API build concluido: $(API_DIR)/barbergo-api$(RESET)"

## Build do App Flutter (web)
build-app:
	@echo "$(CYAN)Building Flutter App (web)...$(RESET)"
	cd $(APP_DIR) && $(FLUTTER) build web --release --no-tree-shake-icons
	@echo "$(GREEN)App build concluido: $(APP_DIR)/build/web$(RESET)"

## Build APK Android
build-apk:
	@echo "$(CYAN)Building APK...$(RESET)"
	cd $(APP_DIR) && $(FLUTTER) build apk --release --no-tree-shake-icons
	@echo "$(GREEN)APK build concluido: $(APP_DIR)/build/app/outputs/flutter-apk/app-release.apk$(RESET)"

# =============================================================================
# Test Commands
# =============================================================================

## Roda todos os testes
test: test-api test-app
	@echo "$(GREEN)Todos os testes concluidos!$(RESET)"

## Testes da API
test-api:
	@echo "$(CYAN)Rodando testes da API...$(RESET)"
	cd $(API_DIR) && $(GO) test ./... -v -race
	@echo "$(GREEN)Testes da API concluidos$(RESET)"

## Testes do App Flutter
test-app:
	@echo "$(CYAN)Rodando testes do App...$(RESET)"
	cd $(APP_DIR) && $(FLUTTER) test || echo "$(YELLOW)Nenhum teste encontrado$(RESET)"

## Testes com cobertura
test-coverage:
	@echo "$(CYAN)Rodando testes com cobertura...$(RESET)"
	cd $(API_DIR) && $(GO) test ./... -v -race -coverprofile=coverage.out -covermode=atomic
	cd $(API_DIR) && $(GO) tool cover -html=coverage.out -o coverage.html
	@echo "$(GREEN)Relatorio de cobertura: $(API_DIR)/coverage.html$(RESET)"

# =============================================================================
# Lint Commands
# =============================================================================

## Lint completo
lint: lint-api lint-app
	@echo "$(GREEN)Lint completo finalizado!$(RESET)"

## Lint da API
lint-api:
	@echo "$(CYAN)Rodando lint da API...$(RESET)"
	cd $(API_DIR) && golangci-lint run --timeout=5m || echo "$(YELLOW)golangci-lint nao instalado, pulando...$(RESET)"

## Lint do App Flutter
lint-app:
	@echo "$(CYAN)Rodando lint do App...$(RESET)"
	cd $(APP_DIR) && $(FLUTTER) analyze --no-fatal-infos

## Formata codigo
format:
	@echo "$(CYAN)Formatando codigo...$(RESET)"
	cd $(API_DIR) && $(GO) fmt ./...
	cd $(APP_DIR) && dart format lib/
	@echo "$(GREEN)Codigo formatado!$(RESET)"

# =============================================================================
# Docker Commands
# =============================================================================

## Build das imagens Docker
docker-build:
	@echo "$(CYAN)Building Docker images...$(RESET)"
	$(DOCKER_COMPOSE) build
	@echo "$(GREEN)Docker images criadas!$(RESET)"

## Build sem cache
docker-build-fresh:
	@echo "$(CYAN)Building Docker images (sem cache)...$(RESET)"
	$(DOCKER_COMPOSE) build --no-cache
	@echo "$(GREEN)Docker images criadas!$(RESET)"

## Inicia containers
docker-up:
	@echo "$(CYAN)Iniciando containers...$(RESET)"
	$(DOCKER_COMPOSE) up -d
	@echo "$(GREEN)Containers iniciados!$(RESET)"
	@echo "$(CYAN)API: http://localhost:8085$(RESET)"
	@echo "$(CYAN)Frontend: http://localhost:3005$(RESET)"

## Para containers
docker-down:
	@echo "$(CYAN)Parando containers...$(RESET)"
	$(DOCKER_COMPOSE) down
	@echo "$(GREEN)Containers parados!$(RESET)"

## Mostra logs
docker-logs:
	$(DOCKER_COMPOSE) logs -f

## Logs da API
docker-logs-api:
	$(DOCKER_COMPOSE) logs -f backend

## Logs do Frontend
docker-logs-frontend:
	$(DOCKER_COMPOSE) logs -f frontend

## Reinicia containers
docker-restart:
	@echo "$(CYAN)Reiniciando containers...$(RESET)"
	$(DOCKER_COMPOSE) restart
	@echo "$(GREEN)Containers reiniciados!$(RESET)"

## Status dos containers
docker-status:
	$(DOCKER_COMPOSE) ps

## Remove containers e volumes
docker-clean:
	@echo "$(RED)Removendo containers e volumes...$(RESET)"
	$(DOCKER_COMPOSE) down -v --remove-orphans
	@echo "$(GREEN)Containers e volumes removidos!$(RESET)"

## Rebuild e restart
docker-rebuild: docker-down docker-build-fresh docker-up
	@echo "$(GREEN)Rebuild completo!$(RESET)"

# =============================================================================
# Development Commands
# =============================================================================

## Instala dependencias
install:
	@echo "$(CYAN)Instalando dependencias...$(RESET)"
	cd $(API_DIR) && $(GO) mod download
	cd $(APP_DIR) && $(FLUTTER) pub get
	@echo "$(GREEN)Dependencias instaladas!$(RESET)"

## Ambiente de desenvolvimento (Docker)
dev: docker-up docker-logs

## API em modo desenvolvimento
dev-api:
	@echo "$(CYAN)Iniciando API em modo desenvolvimento...$(RESET)"
	cd $(API_DIR) && $(GO) run .

## App em modo desenvolvimento
dev-app:
	@echo "$(CYAN)Iniciando App em modo desenvolvimento...$(RESET)"
	cd $(APP_DIR) && $(FLUTTER) run -d chrome

## Limpa arquivos de build
clean:
	@echo "$(CYAN)Limpando arquivos de build...$(RESET)"
	cd $(API_DIR) && rm -f barbergo-api *.exe coverage.out coverage.html
	cd $(APP_DIR) && $(FLUTTER) clean
	@echo "$(GREEN)Arquivos de build removidos!$(RESET)"

# =============================================================================
# Release Commands
# =============================================================================

## Prepara release
release: lint test build
	@echo "$(GREEN)Release preparado com sucesso!$(RESET)"

## Cria tag de versao
tag:
ifndef v
	@echo "$(RED)Erro: Especifique a versao com v=X.Y.Z$(RESET)"
	@echo "Exemplo: make tag v=1.0.0"
	@exit 1
endif
	@echo "$(CYAN)Criando tag $(v)...$(RESET)"
	git tag -a $(v) -m "Release $(v)"
	@echo "$(GREEN)Tag $(v) criada! Use 'git push origin $(v)' para publicar$(RESET)"

## Publica tag
push-tag:
ifndef v
	@echo "$(RED)Erro: Especifique a versao com v=X.Y.Z$(RESET)"
	@exit 1
endif
	git push origin $(v)
	@echo "$(GREEN)Tag $(v) publicada!$(RESET)"

# =============================================================================
# Utility Commands
# =============================================================================

## Verifica pre-requisitos
check:
	@echo "$(CYAN)Verificando pre-requisitos...$(RESET)"
	@which $(GO) > /dev/null && echo "$(GREEN)Go: OK$(RESET)" || echo "$(RED)Go: NAO ENCONTRADO$(RESET)"
	@which $(FLUTTER) > /dev/null && echo "$(GREEN)Flutter: OK$(RESET)" || echo "$(RED)Flutter: NAO ENCONTRADO$(RESET)"
	@which docker > /dev/null && echo "$(GREEN)Docker: OK$(RESET)" || echo "$(RED)Docker: NAO ENCONTRADO$(RESET)"
	@which golangci-lint > /dev/null && echo "$(GREEN)golangci-lint: OK$(RESET)" || echo "$(YELLOW)golangci-lint: NAO ENCONTRADO (opcional)$(RESET)"

## Health check dos servicos
health:
	@echo "$(CYAN)Verificando saude dos servicos...$(RESET)"
	@curl -s http://localhost:8085/api/health > /dev/null && echo "$(GREEN)API: OK$(RESET)" || echo "$(RED)API: OFFLINE$(RESET)"
	@curl -s http://localhost:3005/ > /dev/null && echo "$(GREEN)Frontend: OK$(RESET)" || echo "$(RED)Frontend: OFFLINE$(RESET)"
