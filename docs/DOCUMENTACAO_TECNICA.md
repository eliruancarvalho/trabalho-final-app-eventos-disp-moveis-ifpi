# Documentação Técnica — PorAi

Trabalho final da disciplina Dispositivos Móveis, do Curso de Análise e Desenvolvimento de Sistemas - IFPI Teresina Central.

**Equipe:** Eli Ruan dos Santos Carvalho e Carlos Eduardo Coutinho.
**Repositório GitHub:** https://github.com/eliruancarvalho/trabalho-final-app-eventos-disp-moveis-ifpi

Este documento descreve a arquitetura, os dados, as integrações, a segurança, os testes e as decisões de projeto do **PorAi**. Os diagramas usam [Mermaid](https://mermaid.js.org/) e são renderizados automaticamente no GitHub, GitLab e na maioria dos editores Markdown.

## Sumário

1. [Visão geral](#1-visão-geral)
2. [Rastreabilidade dos requisitos](#2-rastreabilidade-dos-requisitos)
3. [Arquitetura](#3-arquitetura)
4. [Fluxo de navegação](#4-fluxo-de-navegação)
5. [Modelo de dados (Firestore)](#5-modelo-de-dados-firestore)
6. [Fluxos principais](#6-fluxos-principais)
7. [Integração com o Google Maps](#7-integração-com-o-google-maps)
8. [Segurança](#8-segurança)
9. [Desempenho](#9-desempenho)
10. [Acessibilidade e design](#10-acessibilidade-e-design)
11. [Testes](#11-testes)
12. [Padrões de código](#12-padrões-de-código)
13. [Configuração e execução](#13-configuração-e-execução)
14. [Limitações conhecidas e melhorias futuras](#14-limitações-conhecidas-e-melhorias-futuras)

---

## 1. Visão geral

O **PorAi** é um aplicativo para descobrir e organizar eventos. O nome vem da gíria "por aí", expressão usada quando as pessoas combinam de sair. O app permite que usuários autenticados **cadastrem, consultem, editem e excluam eventos** e os visualizem em um **mapa**, com cálculo de rota a partir da posição atual do aparelho.

| Item | Descrição |
|---|---|
| Nome do app | PorAi (o pacote Dart continua `eventos_app`) |
| Plataforma | Flutter / Dart (`sdk: ^3.13.3`), com alvos Android e iOS |
| Gerência de estado | `provider` (`ChangeNotifier`) |
| Autenticação | Firebase Authentication (e-mail/senha e Google) |
| Banco de dados | Cloud Firestore |
| Mapas e localização | `google_maps_flutter`, `geolocator`, Geocoding API, Directions API / Routes API v2 |
| Padrão arquitetural | MVC com camada de serviços e utilitários |

### Funcionalidades

- Login, cadastro, recuperação de senha e login com Google.
- Lista de eventos em tempo real, ordenada por data, com busca por título, descrição ou endereço.
- Criação, edição e exclusão de eventos (somente o autor pode editar ou excluir).
- Mapa com a posição do usuário e marcadores dos eventos.
- Busca de endereços e traçado de rotas com distância e tempo estimado.

### Divisão de responsabilidades da equipe

| Integrante | Responsabilidades |
|---|---|
| **Eli Ruan dos Santos Carvalho** | • **Configuração do Firebase:** criação do projeto, vinculação Android (`google-services.json` e SHA-1), ativação do Authentication (E-mail/Senha e Google), criação do Cloud Firestore e regras de segurança (`firestore.rules`).<br>• **Arquitetura e base do app:** estrutura MVC + Services/Utils, `main.dart` (`MultiProvider`), tema Material 3 (`app_theme.dart`) e controle de sessão (`AuthWrapper`).<br>• **Autenticação:** telas de login, cadastro e recuperação de senha, `AuthController`, `AuthService` (e-mail/senha, Google Sign-In v7 e tradução de erros) e `validators.dart`.<br>• **CRUD de eventos em tempo real:** `UserModel`, `EventoModel`, `FirestoreService` (`Stream`/CRUD), `EventoController` (busca e controle de autoria), `HomeView` e `EventoFormView`.<br>• **Segurança e build final:** proteção da chave da API fora do GitHub (`env.json`, `local.properties`, `Secrets.xcconfig`), validação em emulador e geração do APK de release. |
| **Carlos Eduardo Coutinho** | • **Google Maps e GPS:** configuração do Google Cloud / Maps SDK (Android e iOS), obtenção da localização atual via `geolocator` (permissões e centralização) e exibição de marcadores na `MapView`.<br>• **Busca de endereços e rotas:** `MapsService` (Geocoding API, Directions API com fallback para Routes API v2 e decodificação de `Polyline`), `RouteInfoModel` e `MapController`.<br>• **Desempenho e acessibilidade:** integração lista ↔ mapa (`IndexedStack`, foco automático no evento), `formatters.dart`, `tooltip`, `Semantics` e áreas de toque mínimas (52 dp).<br>• **Testes, documentação e repositório:** testes unitários, de widget e de integração com *fakes* (`test/` e `integration_test/`), revisão com `dart analyze`/`dart format`, documentação técnica e publicação no GitHub. |

---

## 2. Rastreabilidade dos requisitos

Relaciona cada requisito do enunciado ao ponto do código que o atende.

### Requisitos funcionais

| Requisito | Onde está implementado |
|---|---|
| Aplicativo em Flutter | Todo o projeto; ponto de entrada em `lib/main.dart` |
| Arquitetura separada em Models, Views e Controllers | `lib/models/`, `lib/views/`, `lib/controllers/` (seção 3) |
| Banco de dados | Cloud Firestore, acessado por `lib/services/firestore_service.dart` |
| Login | `auth_service.dart` → `entrarComEmailESenha`; tela `login_view.dart` |
| Cadastro | `auth_service.dart` → `cadastrarComEmailESenha`; tela `register_view.dart` |
| Recuperação de senha | `auth_service.dart` → `recuperarSenha`; tela `forgot_password_view.dart` |
| Autenticação com provedor externo | Google, em `auth_service.dart` → `entrarComGoogle` |
| Mapa: exibir localizações | `map_view.dart` (marcadores de eventos e posição atual) |
| Mapa: calcular rotas | `maps_service.dart` → `calcularRota` |
| Mapa: buscar endereços | `maps_service.dart` → `buscarEndereco` |
| Design limpo e minimalista | `lib/utils/app_theme.dart` (Material 3) |

### Requisitos não funcionais

| Requisito | Como é atendido |
|---|---|
| Desempenho | Seção 9 |
| Segurança | Seção 8 |
| Compatibilidade Android/iOS | Pastas `android/` e `ios/` configuradas; ver pendências do iOS na seção 14 |
| Acessibilidade | Seção 10 |

### Estrutura de pastas exigida

| Pasta | Conteúdo |
|---|---|
| `models/` | `evento_model.dart`, `user_model.dart`, `route_info_model.dart` |
| `views/` | Telas: `auth_wrapper`, `login_view`, `register_view`, `forgot_password_view`, `home_view`, `evento_form_view`, `map_view` |
| `controllers/` | `auth_controller.dart`, `evento_controller.dart`, `map_controller.dart` |
| `services/` | `auth_service.dart`, `firestore_service.dart`, `maps_service.dart` |
| `utils/` | `app_constants.dart`, `app_theme.dart`, `formatters.dart`, `validators.dart` |

---

## 3. Arquitetura

O app segue o padrão **MVC** com uma camada de **serviços**. Cada camada só conhece a camada imediatamente abaixo dela:

```mermaid
flowchart TD
    V["Views (telas e widgets)"] -->|"context.watch / context.read"| C["Controllers (ChangeNotifier)"]
    C -->|"chamadas assíncronas"| S["Services"]
    S --> FA[("Firebase Auth")]
    S --> FS[("Cloud Firestore")]
    S --> GM["Google Maps APIs REST"]
    S --> GPS["GPS (geolocator)"]
    C --> M["Models"]
    S --> M
    V --> U["Utils (tema, validadores, formatadores)"]
    C --> U
```

### Responsabilidade de cada camada

| Camada | Responsabilidade | Não deve fazer |
|---|---|---|
| **Models** | Representar dados e converter de/para `Map` (Firestore) | Acessar rede ou banco |
| **Views** | Desenhar a interface, coletar entrada, reagir ao estado dos controllers | Conter regras de negócio ou chamar serviços diretamente |
| **Controllers** | Regras de negócio, estado de carregamento/erro, `notifyListeners()` | Conhecer widgets |
| **Services** | Comunicação com Firebase, Firestore, GPS e APIs REST | Guardar estado de interface |
| **Utils** | Funções puras reutilizáveis (validação, formatação, tema, constantes) | Depender de estado |

### Controllers

| Controller | Estado que mantém | Operações principais |
|---|---|---|
| `AuthController` | Usuário logado, `inicializando`, `carregando`, mensagem de erro | Login, cadastro, recuperação de senha, login com Google, logout; escuta `authStateChanges` |
| `EventoController` | Lista de eventos, termo de busca, `carregando`, `salvando`, erro | Escuta em tempo real, filtrar, criar, atualizar, excluir, `podeGerenciarEvento` |
| `MapController` | Localização atual, endereço buscado, rota, evento selecionado, estados de carregamento, erro | Obter GPS, buscar endereço, traçar rota, limpar rota/busca |

### Injeção de dependência e testabilidade

Todos os controllers e serviços recebem suas dependências pelo construtor (com valor padrão), por exemplo `EventoController({FirestoreService? firestoreService})`. Também por isso o widget raiz (`EventosApp`, em `main.dart`) aceita controllers e `home` opcionais. Nos testes, isso permite substituir Firebase e Google Maps por **fakes**, sem rede.

### Registro dos providers

`main.dart` inicializa o Firebase e registra `AuthController`, `EventoController` e `MapController` em um `MultiProvider` acima do `MaterialApp`.

---

## 4. Fluxo de navegação

O `AuthWrapper` é a porta de entrada: ele observa o `AuthController` e escolhe a tela inicial.

```mermaid
flowchart TD
    A([Início do app]) --> B{AuthWrapper}
    B -->|"inicializando"| L["Tela de carregamento"]
    B -->|"não autenticado"| LG["LoginView"]
    B -->|"autenticado"| H["HomeView"]
    LG --> R["RegisterView"]
    LG --> F["ForgotPasswordView"]
    R --> LG
    F --> LG
    H --> T1["Aba Eventos"]
    H --> T2["Aba Mapa (MapView)"]
    T1 -->|"botão Novo evento / Editar"| EF["EventoFormView"]
    T1 -->|"Ver no mapa"| T2
    H -->|"Sair da conta"| LG
```

Ao autenticar, o `AuthWrapper` chama `EventoController.iniciarEscutaEventos()`. Ao sair, chama `pararEscutaEventos()` e `MapController.limparEstado()`, cancelando o stream e limpando a lista local e o estado do mapa para que nenhum dado permaneça em memória depois do logout.

A `HomeView` usa `IndexedStack` com uma `NavigationBar` de duas abas (**Eventos** e **Mapa**), o que preserva o estado do mapa ao alternar entre abas.

---

## 5. Modelo de dados (Firestore)

```mermaid
erDiagram
    USUARIOS ||--o{ EVENTOS : "cria (criadorId = uid)"
    USUARIOS {
        string uid PK "ID do documento"
        string nome
        string email
        string fotoUrl "opcional (null)"
    }
    EVENTOS {
        string id PK "ID gerado pelo Firestore"
        string titulo
        string descricao
        timestamp dataHora "data e hora do evento"
        string endereco
        number latitude
        number longitude
        string criadorId FK
        string criadorNome
        timestamp criadoEm
    }
```

### Coleção `usuarios/{uid}`

| Campo | Tipo | Observação |
|---|---|---|
| `uid` | string | Igual ao ID do documento |
| `nome` | string | 1 a 120 caracteres |
| `email` | string | até 200 caracteres |
| `fotoUrl` | string ou null | até 500 caracteres |

O perfil é criado no cadastro e, no login, caso ainda não exista (por exemplo no primeiro acesso com Google).

### Coleção `eventos/{eventoId}`

| Campo | Tipo | Restrição nas regras de segurança |
|---|---|---|
| `titulo` | string | 1 a 150 caracteres |
| `descricao` | string | 1 a 2000 caracteres |
| `dataHora` | timestamp | obrigatório |
| `endereco` | string | 1 a 300 caracteres |
| `latitude` | number | entre -90 e 90 |
| `longitude` | number | entre -180 e 180 |
| `criadorId` | string | deve ser o `uid` de quem cria; imutável depois |
| `criadorNome` | string | 1 a 120 caracteres |
| `criadoEm` | timestamp | imutável depois |

### Consultas e índices

A única consulta é `eventos` ordenada por `dataHora` (crescente), usando um campo só. Por isso **não é necessário criar índice composto**. A busca por texto é feita **no cliente** (`EventoController.eventosFiltrados`), já que o Firestore não oferece busca textual parcial nativa.

---

## 6. Fluxos principais

### 6.1 Login com e-mail e senha

```mermaid
sequenceDiagram
    actor U as Usuário
    participant V as LoginView
    participant C as AuthController
    participant S as AuthService
    participant FA as Firebase Auth
    participant FS as Firestore

    U->>V: Preenche e-mail e senha e toca em Entrar
    V->>V: Validators (e-mail e senha)
    V->>C: entrarComEmailESenha()
    C->>S: entrarComEmailESenha()
    S->>FA: signInWithEmailAndPassword
    FA-->>S: credencial
    S->>FS: buscarUsuario / salvarUsuario (se não existir)
    S-->>C: UserModel
    C-->>V: notifyListeners()
    Note over V: AuthWrapper detecta autenticação e abre a HomeView
```

Os códigos de erro do Firebase (`wrong-password`, `user-not-found`, `too-many-requests`, etc.) são traduzidos para mensagens em português em `AuthService._traduzirErroFirebase`.

### 6.2 Login com Google

`AuthService.entrarComGoogle` usa `google_sign_in` v7: inicializa o plugin uma única vez com o `serverClientId`, chama `authenticate()`, troca o `idToken` por uma credencial do Firebase e sincroniza o perfil no Firestore. Se o usuário cancelar a seleção da conta, o método retorna `null` e nenhum erro é exibido.

### 6.3 Criar evento

```mermaid
sequenceDiagram
    actor U as Usuário
    participant V as EventoFormView
    participant MC as MapController
    participant MS as MapsService
    participant EC as EventoController
    participant FS as FirestoreService

    U->>V: Preenche título, descrição, data/hora e endereço
    V->>MC: buscarEndereco(texto)
    MC->>MS: Geocoding API
    MS-->>V: endereço formatado + latitude/longitude
    U->>V: Confirma o local e salva
    V->>EC: criarEvento(..., criador)
    EC->>FS: add(evento.toMap())
    FS-->>EC: ID gerado
    Note over V: O stream da lista atualiza a tela automaticamente
```

Se o usuário salvar sem ter confirmado o endereço, o formulário executa a busca automaticamente antes de gravar. Assim, todo evento tem coordenadas válidas.

### 6.4 Traçar rota até um evento

```mermaid
sequenceDiagram
    actor U as Usuário
    participant V as MapView
    participant MC as MapController
    participant MS as MapsService

    U->>V: Seleciona marcador e toca em Traçar rota
    V->>MC: tracarRotaParaEvento(evento)
    alt posição atual desconhecida
        MC->>MS: obterLocalizacaoAtual() (pede permissão)
    end
    MC->>MS: calcularRota(origem, destino)
    MS-->>MC: RouteInfoModel (pontos, distância, duração)
    MC-->>V: notifyListeners()
    Note over V: A MapView desenha a Polyline e mostra distância e tempo
```

---

## 7. Integração com o Google Maps

`MapsService` concentra GPS e chamadas às APIs, mantendo as views livres de lógica de rede.

| Função | Implementação | API utilizada |
|---|---|---|
| Localização atual | `obterLocalizacaoAtual()` verifica se o GPS está ativo, pede permissão se necessário e lê a posição com precisão alta | `geolocator` |
| Busca de endereço | `buscarEndereco(consulta)` converte o texto em coordenadas (`language=pt-BR`, `region=br`) | Geocoding API |
| Cálculo de rota | `calcularRota(origem, destino)` tenta a Directions API; se ela estiver negada ou falhar, recorre à Routes API v2 | Directions API e Routes API v2 |
| Exibição | `GoogleMap` com `Marker` por evento, marcador do endereço buscado e `Polyline` da rota | `google_maps_flutter` |

A polyline retornada pelas APIs (codificada) é decodificada com `flutter_polyline_points` e convertida para `LatLng`.

### Tratamento de erros

- GPS desligado, permissão negada ou bloqueada permanentemente geram mensagens específicas.
- Os status do Geocoding (`ZERO_RESULTS`, erros de chave ou API desativada) são traduzidos para mensagens legíveis.
- Os erros são guardados em `MapController.mensagemErro` e exibidos na `MapView`.

### APIs que precisam estar ativadas no Google Cloud

Maps SDK for Android, Maps SDK for iOS, Geocoding API e Directions API (ou Routes API).

---

## 8. Segurança

### Autenticação e sessão

- Senhas são tratadas **exclusivamente** pelo Firebase Authentication; o app nunca as armazena.
- O `AuthWrapper` impede o acesso às telas internas sem sessão válida.
- No logout, a escuta de eventos é cancelada e os dados locais são limpos.

### Validação de entrada

Todos os formulários passam por `Validators` (e-mail com expressão regular, senha mínima de 6 caracteres, confirmação de senha, nome e campos obrigatórios) antes de qualquer chamada ao serviço.

### Regras do Firestore (`firestore.rules`)

| Regra | Efeito |
|---|---|
| `usuarios/{uid}`: leitura e escrita só pelo próprio dono; exclusão proibida | Um usuário nunca lê o perfil de outro |
| Perfil validado com `hasOnly([...])` e checagem de tipo e tamanho | Impede campos inesperados |
| `eventos`: leitura para qualquer usuário autenticado | Eventos são públicos entre usuários logados |
| `eventos`: criação exige `criadorId == request.auth.uid` e documento válido | Ninguém cria evento em nome de outro |
| `eventos`: atualização e exclusão só pelo criador; `criadorId` e `criadoEm` imutáveis | Controle de autoria no servidor |
| Qualquer outra coleção: acesso negado | Princípio do menor privilégio |

A regra `podeGerenciarEvento` do `EventoController` existe apenas para **ocultar os botões** de editar e excluir na interface. A proteção real está nas regras do servidor, que não dependem do cliente.

### Segredos e chaves

Há três tipos de credencial no projeto, com riscos diferentes:

| Credencial | Onde está | Observação |
|---|---|---|
| Configuração do Firebase (`google-services.json`) | `android/app/` | É configuração de cliente, não segredo; a proteção vem das regras do Firestore |
| Web Client ID do Google | `lib/utils/app_constants.dart` | Identificador público |
| **Chave do Google Maps** | Arquivos locais ignorados pelo Git (`env.json`, `android/local.properties`, `ios/Flutter/Secrets.xcconfig`) | **Sensível:** mantida fora do código versionado e injetada via `--dart-define-from-file=env.json`, `manifestPlaceholders` e `.xcconfig`. Recomenda-se restringi-la por aplicativo (pacote + SHA-1) e por API no Google Cloud Console |

---

## 9. Desempenho

| Técnica | Onde |
|---|---|
| Lista virtualizada com `ListView.builder` | Lista de eventos em `home_view.dart` |
| Atualizações em tempo real por `Stream`, sem recarregar a tela | `FirestoreService.listarEventos()` |
| Carregamento assíncrono com indicadores de progresso e botões desativados durante operações | Estados `carregando` e `salvando` nos controllers |
| `IndexedStack` mantém o mapa vivo ao trocar de aba, evitando recriar o `GoogleMap` | `home_view.dart` |
| Uso de `const` em widgets estáticos | Todas as views |
| Ordenação feita no servidor (`orderBy`) | `FirestoreService` |
| Liberação de recursos (`dispose` de `TextEditingController` e cancelamento de `StreamSubscription`) | Views de formulário e controllers |

---

## 10. Acessibilidade e design

### Design (Clean UX)

- Tema Material 3 centralizado em `AppTheme`, com paleta reduzida: azul primário, verde-azulado secundário e fundo cinza muito claro.
- Campos com borda arredondada e borda de foco destacada; botões em largura total.
- Navegação simples: duas abas e um botão de ação flutuante.
- Confirmação antes de ações destrutivas (sair da conta e excluir evento).

### Acessibilidade

| Diretriz | Implementação |
|---|---|
| Área de toque mínima | Botões principais com altura mínima de 52 dp (acima dos 48 dp recomendados) |
| Rótulos para leitores de tela | `tooltip` em todos os botões de ícone (sair, editar, excluir, limpar busca, pesquisar, minha localização, fechar, limpar rota) |
| Estrutura semântica | `Semantics(header: true)` nos títulos de tela de login e uso de `Semantics` no formulário de evento |
| Contraste | Texto primário `#0F172A` e secundário `#475569` sobre fundo claro |
| Layout adaptável | `SafeArea` e `SingleChildScrollView` nas telas de formulário, evitando corte de conteúdo com teclado ou fontes grandes |
| Mensagens de erro | Textos descritivos nos campos, e não apenas cor |

---

## 11. Testes

### Inventário

| Arquivo | Tipo | O que cobre |
|---|---|---|
| `test/utils/validators_test.dart` | Unitário | E-mail, senha, confirmação de senha, nome e campo obrigatório |
| `test/utils/formatters_test.dart` | Unitário | Formatação de data, hora e data/hora |
| `test/models/evento_model_test.dart` | Unitário | `toMap`/`fromMap` com `Timestamp` e com texto ISO-8601, `copyWith` de `EventoModel` e `UserModel` |
| `test/controllers/evento_controller_test.dart` | Unitário | Criar, listar em tempo real, filtrar, excluir e permissão de edição por autor |
| `test/controllers/map_controller_test.dart` | Unitário | Geocodificação sem poluir o mapa, busca no mapa, limpeza de estado no logout e validação de chave de API ausente |
| `test/widget_test.dart` | Widget | Validação de campos vazios no login; navegação para cadastro e para recuperação de senha |
| `integration_test/app_test.dart` | Integração | Fluxo login → lista de eventos → filtro de busca |

### Estratégia

- Os testes usam **fakes** que implementam as interfaces de `AuthService`, `FirestoreService` e `MapsService`. Isso isola a lógica do app do Firebase e da rede, torna os testes rápidos e permite repeti-los sem conta nem chave de API.
- Os testes de integração exercitam várias camadas reais (views, controllers, navegação) com serviços simulados. Eles **não** validam a comunicação real com Firebase ou Google Maps.

### Como executar

```bash
dart format .
dart analyze
flutter test                                    # unitários e de widget
flutter test integration_test/app_test.dart     # integração (dispositivo ou emulador)
```

### Roteiro de testes manuais (comunicação real)

Estes cenários dependem de Firebase e Google Cloud configurados e complementam os testes automatizados.

| # | Cenário | Resultado esperado |
|---|---|---|
| 1 | Cadastrar conta nova | Usuário autenticado e documento criado em `usuarios/{uid}` |
| 2 | Login com senha incorreta | Mensagem "E-mail ou senha incorretos." |
| 3 | Recuperar senha com e-mail cadastrado | E-mail de redefinição recebido |
| 4 | Login com Google | Usuário autenticado e perfil criado se for o primeiro acesso |
| 5 | Criar evento com endereço válido | Evento aparece na lista e como marcador no mapa |
| 6 | Criar evento com endereço inexistente | Mensagem "Endereço não encontrado..." e evento não salvo |
| 7 | Editar e excluir evento de outro usuário | Botões ocultos; tentativa direta é bloqueada pelas regras |
| 8 | Dois aparelhos logados; criar evento em um | O outro atualiza a lista sem ação manual |
| 9 | Traçar rota com GPS ativo | Polyline desenhada, com distância e tempo |
| 10 | Traçar rota com GPS desligado | Mensagem pedindo para ativar a localização |
| 11 | Sair da conta | Volta ao login e a lista de eventos é limpa |

---

## 12. Padrões de código

- **Nomenclatura:** nomes descritivos em português para domínio e métodos (`criarEvento`, `entrarComGoogle`, `podeGerenciarEvento`), arquivos em `snake_case` e classes em `PascalCase`, seguindo o estilo do Dart.
- **Comentários:** documentação com `///` em classes e métodos públicos, e comentários curtos nos trechos de lógica menos óbvia, como o fallback de rotas.
- **Indentação e formatação:** padrão do `dart format`.
- **Análise estática:** `flutter_lints` ativado em `analysis_options.yaml`; as pastas de plataforma são excluídas da análise.
- **Tratamento de erros:** serviços lançam `Exception` com mensagem amigável; controllers capturam, guardam a mensagem e notificam a interface.

---

## 13. Configuração e execução

### Pré-requisitos

- Flutter e Dart instalados e no `PATH`.
- Projeto no Firebase com **Authentication** (provedores E-mail/Senha e Google) e **Cloud Firestore** criados.
- Regras de `firestore.rules` publicadas (console do Firebase ou `firebase deploy --only firestore:rules`).
- SHA-1 do app Android cadastrado no Firebase e `android/app/google-services.json` atualizado.
- Projeto no Google Cloud com as APIs listadas na seção 7 ativadas.

### Passos

1. Copie `env.example.json` para `env.json` e informe sua chave em `GOOGLE_MAPS_API_KEY`.
2. Em `android/local.properties`, adicione `MAPS_API_KEY=SUA_CHAVE` (baseado em `android/local.properties.example`).
3. Para iOS, copie `ios/Flutter/Secrets.xcconfig.example` para `ios/Flutter/Secrets.xcconfig` e informe `MAPS_API_KEY`.

```bash
flutter pub get
flutter devices
flutter run --dart-define-from-file=env.json
```

### Permissões

| Plataforma | Declaração |
|---|---|
| Android | `INTERNET`, `ACCESS_FINE_LOCATION` e `ACCESS_COARSE_LOCATION` em `AndroidManifest.xml` |
| iOS | `NSLocationWhenInUseUsageDescription` em `Info.plist` |

---

## 14. Limitações conhecidas e melhorias futuras

| Tema | Situação atual | Sugestão |
|---|---|---|
| Chave do Google Maps | Externalizada para arquivos locais ignorados pelo Git (`env.json`, `android/local.properties` e `ios/Flutter/Secrets.xcconfig`), com exemplos `.example` versionados | Restringir a chave no Google Cloud Console (por pacote/SHA-1 e APIs permitidas) e, em produção, intermediar chamadas REST por backend |
| Configuração do Firebase no iOS | O repositório não inclui `GoogleService-Info.plist` nem `firebase_options.dart`, e `main.dart` chama `Firebase.initializeApp()` sem opções | Rodar `flutterfire configure` e adicionar o plist antes de compilar para iOS |
| Login com Google no iOS | Faltam o `clientId` na inicialização do `google_sign_in` e o esquema de URL (`REVERSED_CLIENT_ID`) no `Info.plist` | Adicionar ambos após a configuração acima |
| Outros provedores | Apenas Google, que já cumpre o requisito de provedor externo | Facebook ou Apple podem ser adicionados em `AuthService` |
| Busca de eventos | Filtro feito no cliente sobre todos os eventos carregados | Para grandes volumes, paginar e filtrar no servidor |
| Chamadas REST direto do app | Geocoding e Directions usam a chave no cliente | Em produção, intermediar por um backend (por exemplo, Cloud Functions) |
| Testes | Cobrem lógica, modelos, utilitários e telas de autenticação com fakes | Acrescentar testes do `MapController`, do `AuthController` e de widget para `MapView` e `EventoFormView`; testes com o Firebase Emulator Suite validando as regras de segurança |
| Acessibilidade | Tooltips, rótulos e áreas de toque adequadas | Ampliar `Semantics` nos cartões de evento e nos elementos do mapa; validar com TalkBack e VoiceOver |
| Modo escuro | Apenas tema claro | Adicionar `darkTheme` |
| Notificações e participação | Não há confirmação de presença nem lembretes | Possível evolução do domínio |
