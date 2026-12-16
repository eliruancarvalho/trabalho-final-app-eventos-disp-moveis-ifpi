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
import 'package:eventos_app/views/login_view.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class _FakeAuthService implements AuthService {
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
    return UserModel(uid: 'u1', nome: nome, email: email);
  }

  @override
  Future<UserModel> entrarComEmailESenha({
    required String email,
    required String senha,
  }) async {
    return UserModel(uid: 'u1', nome: 'Eli', email: email);
  }

  @override
  Future<UserModel?> entrarComGoogle() async => null;

  @override
  Future<void> recuperarSenha(String email) async {}

  @override
  Future<void> sair() async {}
}

class _FakeFirestoreService implements FirestoreService {
  @override
  Future<void> atualizarEvento(EventoModel evento) async {}

  @override
  Future<UserModel?> buscarUsuario(String uid) async => null;

  @override
  Future<String> criarEvento(EventoModel evento) async => 'evt-1';

  @override
  Future<void> excluirEvento(String eventoId) async {}

  @override
  Stream<List<EventoModel>> listarEventos() => Stream.value(const []);

  @override
  Future<void> salvarUsuario(UserModel usuario) async {}
}

class _FakeMapsService implements MapsService {
  @override
  Future<AddressResultModel> buscarEndereco(String consulta) async {
    return const AddressResultModel(
      enderecoFormatado: 'Teresina - PI',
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
      distanciaTexto: '1,2 km',
      duracaoTexto: '5 min',
      enderecoDestino: 'Teresina - PI',
    );
  }

  @override
  Future<LatLng> obterLocalizacaoAtual() async =>
      const LatLng(-5.0892, -42.8019);
}

void main() {
  Widget construirAppTeste() {
    final fakeFirestore = _FakeFirestoreService();
    return EventosApp(
      authController: AuthController(
        authService: _FakeAuthService(),
        firestoreService: fakeFirestore,
        escutarAutenticacao: false,
      ),
      eventoController: EventoController(firestoreService: fakeFirestore),
      mapController: MapController(mapsService: _FakeMapsService()),
      home: const LoginView(),
    );
  }

  testWidgets('Tela de login valida campos vazios e navega para cadastro', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(construirAppTeste());

    // Verifica elementos principais da tela de login.
    expect(find.text('PorAi'), findsOneWidget);
    expect(find.byKey(const Key('login_submit_button')), findsOneWidget);
    expect(find.byKey(const Key('google_login_button')), findsOneWidget);

    // Tenta entrar sem preencher e-mail e senha.
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pump();
    expect(find.text('Informe seu e-mail.'), findsOneWidget);
    expect(find.text('Informe sua senha.'), findsOneWidget);

    // Navega para a tela de cadastro.
    await tester.ensureVisible(find.byKey(const Key('go_to_register_button')));
    await tester.tap(find.byKey(const Key('go_to_register_button')));
    await tester.pumpAndSettle();
    expect(find.text('Criar conta'), findsWidgets);
  });

  testWidgets('Tela de login navega para recuperação de senha', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(construirAppTeste());

    await tester.tap(find.byKey(const Key('forgot_password_button')));
    await tester.pumpAndSettle();

    expect(find.text('Recuperar senha'), findsOneWidget);
    expect(find.byKey(const Key('forgot_submit_button')), findsOneWidget);
  });
}
