# BarberGo - Architecture Documentation

> Architecture Decision Record (ADR) e Documentacao Tecnica
> Versao: 1.0 | Data: 2026-01-07 | Autor: Architecture Sage

---

## 1. Visao Geral da Arquitetura

```
+------------------------------------------------------------------+
|                         BARBERGO SYSTEM                          |
+------------------------------------------------------------------+
|                                                                  |
|  +------------------+          +-----------------------------+   |
|  |   MOBILE APP     |   HTTP   |        BACKEND API          |   |
|  |    (Flutter)     |<-------->|          (Go/Gin)           |   |
|  +------------------+   REST   +-----------------------------+   |
|  |                  |          |                             |   |
|  | +-------------+  |          | +-------------------------+ |   |
|  | | Screens     |  |          | | Controllers             | |   |
|  | +-------------+  |          | |  - Auth                 | |   |
|  | | Services    |  |          | |  - Appointment          | |   |
|  | +-------------+  |          | |  - Service              | |   |
|  | | Models      |  |          | |  - Customer             | |   |
|  | +-------------+  |          | |  - Barber               | |   |
|  | | Providers   |  |          | |  - Analytics            | |   |
|  | +-------------+  |          | |  - Notification         | |   |
|  | | Widgets     |  |          | +-------------------------+ |   |
|  | +-------------+  |          |             |               |   |
|  |                  |          | +-------------------------+ |   |
|  +------------------+          | | Middleware              | |   |
|                                | |  - JWT Auth             | |   |
|                                | |  - RBAC                 | |   |
|                                | |  - Rate Limiter         | |   |
|                                | |  - Security Headers     | |   |
|                                | +-------------------------+ |   |
|                                |             |               |   |
|                                | +-------------------------+ |   |
|                                | | Models + GORM           | |   |
|                                | +-------------------------+ |   |
|                                |             |               |   |
|                                | +-------------------------+ |   |
|                                | | SQLite Database         | |   |
|                                | +-------------------------+ |   |
|                                +-----------------------------+   |
|                                                                  |
+------------------------------------------------------------------+
```

---

## 2. Estrutura de Diretorios

### 2.1 Backend (Go)

```
api/
|-- main.go                    # Ponto de entrada, configuracao de rotas
|-- config/
|   |-- config.go              # Configuracoes da aplicacao (env vars)
|   |-- database.go            # Conexao com banco de dados
|
|-- controllers/               # Handlers HTTP (Camada de Apresentacao)
|   |-- auth_controller.go     # Login, Signup, Password Reset
|   |-- appointment_controller.go
|   |-- service_controller.go
|   |-- customer_controller.go
|   |-- barber_controller.go
|   |-- analytics_controller.go
|   |-- notification_controller.go
|
|-- middleware/                # Interceptadores de requisicao
|   |-- jwt_middleware.go      # Autenticacao JWT
|   |-- rbac_middleware.go     # Controle de acesso baseado em roles
|   |-- rate_limiter.go        # Limitacao de taxa de requisicoes
|   |-- security.go            # Headers de seguranca
|
|-- models/                    # Entidades de dominio + DTOs
|   |-- user.go                # Entidade User
|   |-- appointment.go         # Entidade Appointment
|   |-- service.go             # Entidade Service
|   |-- customer.go            # Entidade Customer
|   |-- barber.go              # Entidade Barber + Response DTO
|   |-- work_schedule.go       # Entidade WorkSchedule
|   |-- notification.go        # Entidade Notification
|   |-- dto.go                 # DTOs compartilhados
|   |-- refresh_token.go       # Token de refresh
|   |-- password_reset.go      # Token de reset de senha
|   |-- analytics.go           # Modelos de analytics
|
|-- utils/                     # Utilitarios
|   |-- jwt.go                 # Geracao e validacao de tokens
|   |-- pagination.go          # Helpers de paginacao
|
|-- scripts/                   # Scripts auxiliares
    |-- seed_admin.go          # Seed de usuario admin
    |-- migrate_existing_users.go
```

### 2.2 Frontend (Flutter)

```
app/lib/
|-- main.dart                  # Ponto de entrada
|
|-- core/                      # Configuracoes globais
|   |-- theme/
|       |-- app_colors.dart    # Paleta de cores
|       |-- app_spacing.dart   # Espacamentos padronizados
|       |-- app_theme.dart     # Temas light/dark
|       |-- app_typography.dart # Tipografia
|
|-- models/                    # Modelos de dados
|   |-- user_model.dart
|   |-- appointment_model.dart
|   |-- service_model.dart
|   |-- customer_model.dart
|   |-- analytics_model.dart
|
|-- services/                  # Camada de comunicacao com API
|   |-- auth_service.dart
|   |-- appointment_service.dart
|   |-- service_service.dart
|   |-- customer_service.dart
|   |-- analytics_service.dart
|
|-- providers/                 # State Management (Provider)
|   |-- theme_provider.dart
|
|-- screens/                   # Telas da aplicacao
|   |-- login_screen.dart
|   |-- signup_screen.dart
|   |-- forgot_password_screen.dart
|   |-- home_screen.dart
|   |-- main_screen.dart
|   |-- appointment_*.dart     # CRUD de agendamentos
|   |-- service_*.dart         # CRUD de servicos
|   |-- customer_*.dart        # CRUD de clientes
|   |-- analytics_screen.dart
|   |-- settings/
|       |-- settings_screen.dart
|
|-- widgets/                   # Componentes reutilizaveis
    |-- common/
    |   |-- app_button.dart
    |   |-- app_card.dart
    |   |-- app_loading.dart
    |   |-- app_text_field.dart
    |   |-- empty_state.dart
    |   |-- gradient_background.dart
    |
    |-- navigation/
    |   |-- bottom_nav_bar.dart
    |
    |-- custom_button.dart     # [DEPRECADO - usar common/app_button]
    |-- custom_text_field.dart # [DEPRECADO - usar common/app_text_field]
```

---

## 3. Fluxo de Dados

### 3.1 Fluxo de Autenticacao

```
+--------+    1. Login Request     +-----------+
| Mobile | ----------------------> | API       |
| App    |                         | /api/login|
+--------+                         +-----------+
    |                                   |
    |                                   v
    |                          +----------------+
    |                          | Auth Controller|
    |                          +----------------+
    |                                   |
    |                                   v
    |                          +----------------+
    |                          | Validate       |
    |                          | Credentials    |
    |                          +----------------+
    |                                   |
    |                                   v
    |                          +----------------+
    |                          | Generate       |
    |                          | Access Token   |
    |                          | + Refresh Token|
    |                          +----------------+
    |                                   |
    |    2. Tokens + User Info         |
    | <--------------------------------+
    |
    v
+------------------+
| Store in         |
| SharedPreferences|
+------------------+
```

### 3.2 Fluxo de Requisicao Protegida

```
+--------+   1. Request + Bearer Token   +---------------+
| Mobile | ----------------------------> | API Endpoint  |
| App    |                               +---------------+
+--------+                                      |
                                                v
                                       +----------------+
                                       | JWT Middleware |
                                       | - Validate     |
                                       | - Extract Claims|
                                       +----------------+
                                                |
                                                v
                                       +----------------+
                                       | RBAC Middleware|
                                       | - Check Role   |
                                       +----------------+
                                                |
                                                v
                                       +----------------+
                                       | Rate Limiter   |
                                       | - Check Limit  |
                                       +----------------+
                                                |
                                                v
                                       +----------------+
                                       | Controller     |
                                       | - Business Logic|
                                       +----------------+
                                                |
                                                v
                                       +----------------+
                                       | GORM/Database  |
                                       +----------------+
```

---

## 4. Padroes Arquiteturais Identificados

### 4.1 Backend (Go)

| Padrao | Implementacao | Status |
|--------|---------------|--------|
| **MVC-like** | Controllers + Models | Parcial |
| **Repository Pattern** | Nao implementado (GORM direto nos controllers) | Ausente |
| **Middleware Chain** | JWT, RBAC, Rate Limiter, Security | Implementado |
| **DTO Pattern** | UserResponse, BarberResponse | Parcial |
| **Factory Pattern** | DefaultWorkSchedule() | Pontual |
| **Singleton** | config.DB, ipLimiter, userLimiter | Implementado |

### 4.2 Frontend (Flutter)

| Padrao | Implementacao | Status |
|--------|---------------|--------|
| **Service Layer** | *_service.dart classes | Implementado |
| **Provider Pattern** | ThemeProvider | Parcial |
| **Model Pattern** | *_model.dart classes | Implementado |
| **Widget Composition** | widgets/common/* | Implementado |
| **Screen-based Navigation** | screens/* | Implementado |

---

## 5. Analise de Divida Tecnica

### 5.1 Problemas Identificados

#### CRITICO

1. **Acoplamento Direto com Banco de Dados nos Controllers**
   - Arquivo: `api/controllers/*.go`
   - Problema: `config.DB` usado diretamente nos controllers
   - Impacto: Impossibilita testes unitarios, viola SRP
   - Solucao: Implementar Repository Pattern

2. **URL Base Hardcoded nos Services**
   - Arquivos: `app/lib/services/*.dart`
   - Problema: `baseUrl = 'http://localhost:8085/api'`
   - Impacto: Necessita recompilacao para trocar ambiente
   - Solucao: Usar configuracao injetada via environment

3. **Duplicacao de Codigo nos Services Flutter**
   - Arquivos: `*_service.dart`
   - Problema: `_getHeaders()` duplicado em todos os services
   - Solucao: Criar BaseService ou HttpClient compartilhado

#### ALTO

4. **Instanciacao de AuthService() em cada Requisicao**
   - Arquivo: `app/lib/services/*_service.dart`
   - Problema: `AuthService().getToken()` cria nova instancia
   - Impacto: Ineficiencia, dificulta testes
   - Solucao: Injecao de dependencia ou singleton

5. **Falta de Camada de Service no Backend**
   - Problema: Logica de negocio nos controllers
   - Impacto: Controllers inflados, dificil reutilizacao
   - Solucao: Criar camada de services entre controllers e models

6. **Tratamento de Erros Inconsistente**
   - Problema: Mensagens genericas "Failed to..."
   - Impacto: Dificuldade de debugging, UX pobre
   - Solucao: Criar hierarquia de excecoes/erros

#### MEDIO

7. **Widgets Duplicados**
   - Problema: `custom_button.dart` vs `app_button.dart`
   - Solucao: Remover widgets deprecados

8. **Falta de Validacao nos DTOs do Flutter**
   - Problema: Models aceitam qualquer dado
   - Solucao: Adicionar validacoes nos fromJson

9. **Paginacao Inconsistente**
   - Backend: `page_size`, Frontend: `limit`
   - Solucao: Padronizar nomenclatura

---

## 6. Recomendacoes de Melhorias

### 6.1 Arquitetura Backend - Curto Prazo

#### Implementar Repository Pattern

```go
// repository/appointment_repository.go
type AppointmentRepository interface {
    Create(appointment *models.Appointment) error
    FindByID(id uint) (*models.Appointment, error)
    FindByUserID(userID uint, pagination PaginationParams) ([]models.Appointment, int64, error)
    Update(appointment *models.Appointment) error
    Delete(id uint) error
}

type appointmentRepository struct {
    db *gorm.DB
}

func NewAppointmentRepository(db *gorm.DB) AppointmentRepository {
    return &appointmentRepository{db: db}
}
```

#### Criar Service Layer

```go
// service/appointment_service.go
type AppointmentService interface {
    CreateAppointment(userID uint, input CreateAppointmentInput) (*models.Appointment, error)
    GetUserAppointments(userID uint, role string, pagination PaginationParams) ([]models.Appointment, int64, error)
}

type appointmentService struct {
    repo AppointmentRepository
}
```

### 6.2 Arquitetura Frontend - Curto Prazo

#### Criar Cliente HTTP Base

```dart
// lib/core/network/api_client.dart
class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;
  ApiClient._internal();

  final String _baseUrl = const String.fromEnvironment('API_URL', defaultValue: 'http://localhost:8085/api');

  Future<Map<String, String>> _getHeaders() async {
    final token = await _authService.getToken();
    return {
      'Content-Type': 'application/json; charset=UTF-8',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<http.Response> get(String endpoint) async {
    return http.get(Uri.parse('$_baseUrl$endpoint'), headers: await _getHeaders());
  }

  Future<http.Response> post(String endpoint, Map<String, dynamic> body) async {
    return http.post(
      Uri.parse('$_baseUrl$endpoint'),
      headers: await _getHeaders(),
      body: jsonEncode(body),
    );
  }
  // ... put, delete
}
```

#### Implementar Result Pattern

```dart
// lib/core/utils/result.dart
sealed class Result<T> {}

class Success<T> extends Result<T> {
  final T data;
  Success(this.data);
}

class Failure<T> extends Result<T> {
  final String message;
  final int? statusCode;
  Failure(this.message, [this.statusCode]);
}
```

### 6.3 Estrutura Proposta - Longo Prazo

```
api/
|-- cmd/
|   |-- server/
|       |-- main.go            # Ponto de entrada
|
|-- internal/
|   |-- config/                # Configuracoes
|   |-- domain/
|   |   |-- entity/            # Entidades de dominio
|   |   |-- repository/        # Interfaces de repositorio
|   |   |-- service/           # Logica de negocio
|   |
|   |-- infrastructure/
|   |   |-- persistence/       # Implementacoes de repositorio
|   |   |-- security/          # JWT, RBAC
|   |
|   |-- interface/
|       |-- http/
|           |-- handler/       # Controllers/Handlers
|           |-- middleware/    # Middlewares
|           |-- dto/           # Request/Response DTOs
|
|-- pkg/                       # Pacotes reutilizaveis
    |-- pagination/
    |-- errors/
```

---

## 7. Matriz de Responsabilidades (RBAC)

```
+------------------+--------+---------+----------+
| Recurso          | Admin  | Barber  | Customer |
+------------------+--------+---------+----------+
| Services (R)     |   X    |    X    |    X     |
| Services (CUD)   |   X    |    -    |    -     |
| Customers (CRUD) |   X    |    X    |    -     |
| Appointments (C) |   X    |    X    |    X     |
| Appointments (R) |  ALL   |   ALL   |   OWN    |
| Appointments (UD)|  ALL   |   ALL   |   OWN    |
| Analytics        |   X    |    -    |    -     |
| Barbers (R)      |   X    |    X    |    X     |
| Barbers (CUD)    |   X    |    -    |    -     |
| Notifications    |   X    |    X    |    X     |
+------------------+--------+---------+----------+
```

---

## 8. Decisoes Arquiteturais (ADRs)

### ADR-001: Uso de SQLite como Banco de Dados

**Contexto:** Sistema de gerenciamento para barbearias de pequeno/medio porte.

**Decisao:** Usar SQLite como banco de dados principal.

**Consequencias:**
- (+) Simplicidade de deploy (arquivo unico)
- (+) Sem necessidade de servidor de banco
- (+) Performance adequada para o volume esperado
- (-) Limitacoes em cenarios de alta concorrencia
- (-) Dificuldade de escalar horizontalmente

**Status:** Aceito

---

### ADR-002: Arquitetura Monolitica

**Contexto:** MVP de aplicacao mobile com backend.

**Decisao:** Manter arquitetura monolitica.

**Consequencias:**
- (+) Simplicidade de desenvolvimento
- (+) Facilidade de deploy
- (+) Menor complexidade operacional
- (-) Escala limitada
- (-) Deployment completo para qualquer mudanca

**Status:** Aceito (revisar ao escalar)

---

### ADR-003: JWT para Autenticacao

**Contexto:** Necessidade de autenticacao stateless para API REST.

**Decisao:** Usar JWT com access token (15min) + refresh token (7 dias).

**Consequencias:**
- (+) Stateless - escalavel
- (+) Suporte a refresh token
- (-) Nao permite revogacao imediata de access tokens
- (-) Token size maior que session ID

**Status:** Aceito

---

### ADR-004: Provider para State Management (Flutter)

**Contexto:** Necessidade de gerenciamento de estado no app mobile.

**Decisao:** Usar Provider como solucao de state management.

**Consequencias:**
- (+) Integrado ao Flutter
- (+) Simples de aprender
- (+) Bom para apps de medio porte
- (-) Pode ficar complexo em apps muito grandes
- (-) Menos features que Riverpod/Bloc

**Status:** Aceito

---

## 9. Metricas de Qualidade Recomendadas

### Backend (Go)

- Cobertura de testes: > 70%
- Cyclomatic complexity: < 15 por funcao
- Numero de dependencias por package: < 5

### Frontend (Flutter)

- Cobertura de testes: > 60%
- Widgets por arquivo: < 3
- Lines per file: < 300

---

## 10. Proximos Passos Prioritarios

1. **[P0]** Extrair URL base para configuracao de ambiente (Flutter)
2. **[P0]** Criar HttpClient compartilhado (Flutter)
3. **[P1]** Implementar Repository Pattern (Go)
4. **[P1]** Adicionar testes unitarios nos controllers
5. **[P2]** Criar Service Layer (Go)
6. **[P2]** Implementar tratamento de erros consistente
7. **[P3]** Migrar para arquitetura Clean Architecture

---

## Historico de Revisoes

| Versao | Data       | Autor            | Mudancas                    |
|--------|------------|------------------|-----------------------------|
| 1.0    | 2026-01-07 | Architecture Sage| Documento inicial           |

---

> Este documento deve ser atualizado a cada decisao arquitetural significativa.
