# PorAi — Trabalho Final de Dispositivos Móveis (Flutter)

Trabalho final da disciplina Dispositivos Móveis, do Curso de Análise e Desenvolvimento de Sistemas - IFPI Teresina Central.

**Equipe e Divisão de Responsabilidades:**

| Integrante | Responsabilidades |
|---|---|
| **Eli Ruan dos Santos Carvalho** | • **Configuração do Firebase:** criação do projeto, vinculação Android (`google-services.json` e SHA-1), ativação do Authentication (E-mail/Senha e Google), criação do Cloud Firestore e regras de segurança (`firestore.rules`).<br>• **Arquitetura e base do app:** estrutura MVC + Services/Utils, `main.dart` (`MultiProvider`), tema Material 3 (`app_theme.dart`) e controle de sessão (`AuthWrapper`).<br>• **Autenticação:** telas de login, cadastro e recuperação de senha, `AuthController`, `AuthService` (e-mail/senha, Google Sign-In v7 e tradução de erros) e `validators.dart`.<br>• **CRUD de eventos em tempo real:** `UserModel`, `EventoModel`, `FirestoreService` (`Stream`/CRUD), `EventoController` (busca e controle de autoria), `HomeView` e `EventoFormView`.<br>• **Segurança e build final:** proteção da chave da API fora do GitHub (`env.json`, `local.properties`, `Secrets.xcconfig`), validação em emulador e geração do APK de release. |
| **Carlos Eduardo Coutinho** | • **Google Maps e GPS:** configuração do Google Cloud / Maps SDK (Android e iOS), obtenção da localização atual via `geolocator` (permissões e centralização) e exibição de marcadores na `MapView`.<br>• **Busca de endereços e rotas:** `MapsService` (Geocoding API, Directions API com fallback para Routes API v2 e decodificação de `Polyline`), `RouteInfoModel` e `MapController`.<br>• **Desempenho e acessibilidade:** integração lista ↔ mapa (`IndexedStack`, foco automático no evento), `formatters.dart`, `tooltip`, `Semantics` e áreas de toque mínimas (52 dp).<br>• **Testes, documentação e repositório:** testes unitários, de widget e de integração com *fakes* (`test/` e `integration_test/`), revisão com `dart analyze`/`dart format`, documentação técnica e publicação no GitHub. |

Aplicativo móvel desenvolvido em **Flutter** para descoberta, cadastro e localização de eventos com autenticação segura via **Firebase Authentication**, armazenamento em tempo real no **Cloud Firestore** e integração oficial com o **Google Maps** (localização via GPS, busca de endereços e cálculo de rotas).

> 📘 **Documentação técnica completa** (arquitetura, diagramas, modelo de dados, fluxos, segurança, testes e limitações): [`docs/DOCUMENTACAO_TECNICA.md`](docs/DOCUMENTACAO_TECNICA.md)

---

## Funcionalidades Implementadas

- **Autenticação completa (Firebase Authentication):**
  - Login com e-mail e senha
  - Cadastro de nova conta com perfil salvo no Firestore
  - Recuperação de senha por e-mail
  - Autenticação com conta Google (`google_sign_in` v7)
  - Encerramento seguro de sessão (logout)
- **Gestão de Eventos em Tempo Real (Cloud Firestore):**
  - Listagem reativa ordenada por data/hora (`Stream`)
  - Filtro de busca por título, descrição ou endereço
  - Criação, edição e exclusão de eventos (somente o autor pode editar/excluir)
- **Integração Oficial com Google Maps (`google_maps_flutter`):**
  - Exibição da localização atual do usuário via GPS (`geolocator`) e marcadores de todos os eventos
  - Busca de endereços com conversão automática para coordenadas (Geocoding API)
  - Cálculo e desenho de rotas (Polyline) da posição atual até o evento ou endereço buscado, exibindo distância e tempo estimado (Directions API com fallback automático para Routes API v2)

---

## Arquitetura do Projeto

O projeto segue uma arquitetura limpa, escalável e desacoplada baseada em **MVC + Services/Utils** com gerenciamento de estado via `Provider`:

```text
lib/
├── main.dart                # Inicialização do Firebase, MultiProvider e tema global
├── models/                  # Modelos de dados e serialização Firestore/JSON
│   ├── user_model.dart
│   ├── evento_model.dart
│   └── route_info_model.dart
├── views/                   # Telas e componentes visuais (Clean UX e Acessibilidade)
│   ├── auth_wrapper.dart
│   ├── login_view.dart
│   ├── register_view.dart
│   ├── forgot_password_view.dart
│   ├── home_view.dart
│   ├── evento_form_view.dart
│   └── map_view.dart
├── controllers/             # Lógica de negócios e estado (ChangeNotifier / Provider)
│   ├── auth_controller.dart
│   ├── evento_controller.dart
│   └── map_controller.dart
├── services/                # Comunicação com Firebase, GPS e APIs REST do Google Maps
│   ├── auth_service.dart
│   ├── firestore_service.dart
│   └── maps_service.dart
└── utils/                   # Validadores, formatadores, constantes e tema Material 3
    ├── app_constants.dart
    ├── app_theme.dart
    ├── formatters.dart
    └── validators.dart
```

---

## Requisitos Não Funcionais Atendidos

- **Desempenho:** Uso de `const`, carregamento assíncrono com indicadores visuais, listas sob demanda (`ListView.builder`) e rebuilds granulares com `Provider`.
- **Segurança:**
  - Senhas gerenciadas exclusivamente pelo Firebase Authentication.
  - Rotas protegidas pelo `AuthWrapper` (sem login não acessa dados internos).
  - Validação de todos os formulários via `Validators`.
  - Regras de segurança do Cloud Firestore versionadas em [`firestore.rules`](firestore.rules) garantindo isolamento de perfis e controle de autoria nos eventos.
- **Compatibilidade:** Configurado para **Android** e **iOS** (permissões de localização e chaves de API).
- **Acessibilidade:** Contraste adequado, botões com altura mínima de 52dp, `Semantics`, `tooltip` em botões de ícone e layouts responsivos com rolagem segura (`SafeArea` + `SingleChildScrollView`).

---

## Tecnologias e Pacotes

- **Flutter & Dart** (`sdk: ^3.13.3`)
- **Firebase:** `firebase_core`, `firebase_auth`, `cloud_firestore`
- **Google Sign-In:** `google_sign_in`
- **Google Maps e Localização:** `google_maps_flutter`, `geolocator`, `flutter_polyline_points`, `http`
- **Estado e Formatação:** `provider`, `intl`
- **Qualidade e Testes:** `flutter_lints`, `flutter_test`, `integration_test`

---

## Como Configurar e Executar

### 1. Pré-requisitos
- Flutter SDK instalado e configurado no `PATH`
- Projeto Firebase configurado com:
  - **Authentication:** provedores *E-mail/Senha* e *Google* ativados
  - **SHA-1** cadastrado nas configurações do app Android e `android/app/google-services.json` atualizado
  - **Cloud Firestore:** banco criado e regras de [`firestore.rules`](firestore.rules) publicadas
- Projeto Google Cloud com as APIs habilitadas:
  - *Maps SDK for Android* / *Maps SDK for iOS*
  - *Geocoding API*
  - *Directions API* (ou *Routes API*)

### 2. Configurar a chave da API do Google Maps (fora do controle de versão)

Por segurança, a chave do Google Maps **não é versionada** no repositório. Antes de compilar ou rodar o aplicativo localmente:

1. **Dart (Geocoding e Directions/Routes):** copie [`env.example.json`](env.example.json) para `env.json` (ignorado pelo Git) e preencha sua chave em `GOOGLE_MAPS_API_KEY`.
2. **Android (Maps SDK):** adicione a linha `MAPS_API_KEY=SUA_CHAVE` no arquivo `android/local.properties` (veja [`android/local.properties.example`](android/local.properties.example)).
3. **iOS (Maps SDK):** copie [`ios/Flutter/Secrets.xcconfig.example`](ios/Flutter/Secrets.xcconfig.example) para `ios/Flutter/Secrets.xcconfig` e preencha `MAPS_API_KEY`.

### 3. Instalar dependências e rodar no dispositivo conectado
```bash
flutter pub get
flutter devices
flutter run --dart-define-from-file=env.json
```

Para gerar o APK de release com a chave injetada:
```bash
flutter build apk --release --dart-define-from-file=env.json
```

---

## Testes e Qualidade de Código

- **Análise estática e formatação:**
  ```bash
  dart format .
  dart analyze
  ```
- **Testes unitários e de widget (`test/`):**
  ```bash
  flutter test
  ```
- **Testes de integração (`integration_test/`):**
  ```bash
  flutter test integration_test/app_test.dart
  ```
