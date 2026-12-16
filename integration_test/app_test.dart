import 'dart:async';

import 'package:eventos_app/controllers/auth_controller.dart';
import 'package:eventos_app/controllers/evento_controller.dart';
import 'package:eventos_app/controllers/map_controller.dart';
import 'package:eventos_app/main.dart';
import 'package:eventos_app/models/evento_model.dart';
import 'package:eventos_app/models/route_info_model.dart';
import 'package:eventos_app/models/user_model.dart';
import 'package:eventos_app/services/auth_service.dart';
import 'package:eventos_app/services/firestore_service.dart';
import 'package:eventos_app/services/maps_service.dart';
import 'package:eventos_app/views/auth_wrapper.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:integration_test/integration_test.dart';

class _IntegrationFakeAuthService implements AuthService {
  @override
  Stream<User?> get authStateChanges => const Stream<User?>.empty();

  @override
  User? get usuarioAtual => null;

  @override
  Future<UserModel> cadastrarComEmailESenha({
    required String nome,
    required String email,
    required String senha,
  }) async {
    return UserModel(uid: 'uid-teste', nome: nome, email: email);
  }

  @override
  Future<UserModel> entrarComEmailESenha({
    required String email,
    required String senha,
  }) async {
    return UserModel(uid: 'uid-teste', nome: 'Eli Teste', email: email);
  }

  @override
  Future<UserModel?> entrarComGoogle() async => null;

  @override
  Future<void> recuperarSenha(String email) async {}

  @override
  Future<void> sair() async {}
}

class _IntegrationFakeFirestoreService implements FirestoreService {
  final _eventos = [
    EventoModel(
      id: 'evt-1',
      titulo: 'Feira de Tecnologia IFPI',
      descricao: 'Apresentação do trabalho final de PDM.',
      dataHora: DateTime(2026, 12, 15, 18, 0),
      endereco: 'Praça da Liberdade, Teresina - PI',
      latitude: -5.0892,
      longitude: -42.8019,
      criadorId: 'uid-teste',
      criadorNome: 'Eli Teste',
      criadoEm: DateTime(2026, 12, 7),
    ),
    EventoModel(
      id: 'evt-2',
      titulo: 'Show Acústico no Parque',
      descricao: 'Apresentação musical ao ar livre.',
      dataHora: DateTime(2026, 12, 20, 19, 30),
      endereco: 'Parque da Cidadania, Teresina - PI',
      latitude: -5.085,
      longitude: -42.805,
      criadorId: 'uid-outro',
      criadorNome: 'Maria',
      criadoEm: DateTime(2026, 12, 8),
    ),
  ];

  @override
  Future<void> atualizarEvento(EventoModel evento) async {}

  @override
  Future<UserModel?> buscarUsuario(String uid) async => null;

  @override
  Future<String> criarEvento(EventoModel evento) async => 'evt-2';

  @override
  Future<void> excluirEvento(String eventoId) async {}

  @override
  Stream<List<EventoModel>> listarEventos() => Stream.value(_eventos);

  @override
  Future<void> salvarUsuario(UserModel usuario) async {}
}

class _IntegrationFakeMapsService implements MapsService {
  @override
  Future<AddressResultModel> buscarEndereco(String consulta) async {
    return const AddressResultModel(
      enderecoFormatado: 'IFPI Campus Teresina Central',
      latitude: -5.0892,
      longitude: -42.8019,
    );
  }

  @override
  Future<RouteInfoModel> calcularRota({
    required LatLng origem,
    required LatLng destino,
    String enderecoDestino = '',
  }) async {
    return const RouteInfoModel(
      pontos: [LatLng(-5.0892, -42.8019)],
      distanciaTexto: '2,5 km',
      duracaoTexto: '8 min',
      enderecoDestino: 'IFPI Campus Teresina Central',
    );
  }

  @override
  Future<LatLng> obterLocalizacaoAtual() async =>
      const LatLng(-5.0892, -42.8019);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Fluxo integrado: login -> lista de eventos -> filtro de busca', (
    WidgetTester tester,
  ) async {
    final fakeFirestore = _IntegrationFakeFirestoreService();

    await tester.pumpWidget(
      EventosApp(
        authController: AuthController(
          authService: _IntegrationFakeAuthService(),
          firestoreService: fakeFirestore,
          escutarAutenticacao: false,
        ),
        eventoController: EventoController(firestoreService: fakeFirestore),
        mapController: MapController(
          mapsService: _IntegrationFakeMapsService(),
        ),
        home: const AuthWrapper(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Confirma que inicia na tela de Login.
    expect(find.text('PorAi'), findsOneWidget);

    // 2. Preenche credenciais válidas e entra no aplicativo.
    await tester.enterText(
      find.byKey(const Key('login_email_field')),
      'eli@ifpi.edu.br',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_field')),
      '123456',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    // 3. Confirma transição para a HomeView e exibição dos eventos.
    expect(find.text('Olá, Eli Teste'), findsOneWidget);
    expect(find.text('Feira de Tecnologia IFPI'), findsOneWidget);
    expect(find.text('Show Acústico no Parque'), findsOneWidget);

    // 4. Testa o filtro de busca por título e por endereço.
    final campoBusca = find.byKey(const Key('events_search_field'));
    await tester.enterText(campoBusca, 'IFPI');
    await tester.pumpAndSettle();
    expect(find.text('Feira de Tecnologia IFPI'), findsOneWidget);
    expect(find.text('Show Acústico no Parque'), findsNothing);

    await tester.enterText(campoBusca, 'Cidadania');
    await tester.pumpAndSettle();
    expect(find.text('Feira de Tecnologia IFPI'), findsNothing);
    expect(find.text('Show Acústico no Parque'), findsOneWidget);

    await tester.enterText(campoBusca, '');
    await tester.pumpAndSettle();
    expect(find.text('Feira de Tecnologia IFPI'), findsOneWidget);
    expect(find.text('Show Acústico no Parque'), findsOneWidget);
  });
}
