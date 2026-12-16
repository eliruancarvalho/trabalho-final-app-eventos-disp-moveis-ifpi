import 'dart:async';

import 'package:eventos_app/controllers/evento_controller.dart';
import 'package:eventos_app/models/evento_model.dart';
import 'package:eventos_app/models/user_model.dart';
import 'package:eventos_app/services/firestore_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// Implementação em memória de [FirestoreService] para testes unitários
/// isolados, sem necessidade de conexão com a internet ou Firebase real.
class FakeFirestoreService implements FirestoreService {
  final _streamController = StreamController<List<EventoModel>>.broadcast();
  final List<EventoModel> _armazenados = [];
  int _contadorId = 1;

  void emitirAtualizacao() {
    _streamController.add(List.unmodifiable(_armazenados));
  }

  @override
  Stream<List<EventoModel>> listarEventos() => _streamController.stream;

  @override
  Future<String> criarEvento(EventoModel evento) async {
    final novoId = 'evt-${_contadorId++}';
    _armazenados.add(evento.copyWith(id: novoId));
    emitirAtualizacao();
    return novoId;
  }

  @override
  Future<void> atualizarEvento(EventoModel evento) async {
    final index = _armazenados.indexWhere((e) => e.id == evento.id);
    if (index != -1) {
      _armazenados[index] = evento;
      emitirAtualizacao();
    }
  }

  @override
  Future<void> excluirEvento(String eventoId) async {
    _armazenados.removeWhere((e) => e.id == eventoId);
    emitirAtualizacao();
  }

  @override
  Future<UserModel?> buscarUsuario(String uid) async => null;

  @override
  Future<void> salvarUsuario(UserModel usuario) async {}

  Future<void> fechar() => _streamController.close();
}

void main() {
  group('EventoController', () {
    late FakeFirestoreService fakeFirestore;
    late EventoController controller;

    const criador = UserModel(
      uid: 'uid-dono',
      nome: 'Eli',
      email: 'eli@ifpi.edu.br',
    );

    setUp(() {
      fakeFirestore = FakeFirestoreService();
      controller = EventoController(firestoreService: fakeFirestore);
      controller.iniciarEscutaEventos();
    });

    tearDown(() async {
      controller.dispose();
      await fakeFirestore.fechar();
    });

    test('cria, lista em tempo real e filtra eventos corretamente', () async {
      final ok1 = await controller.criarEvento(
        titulo: 'Workshop Flutter',
        descricao: 'Desenvolvimento mobile moderno',
        dataHora: DateTime(2026, 12, 10, 14, 0),
        endereco: 'IFPI Campus Central',
        latitude: -5.0892,
        longitude: -42.8019,
        criador: criador,
      );

      final ok2 = await controller.criarEvento(
        titulo: 'Show de Música',
        descricao: 'Apresentação cultural',
        dataHora: DateTime(2026, 12, 12, 20, 0),
        endereco: 'Parque da Cidadania',
        latitude: -5.085,
        longitude: -42.805,
        criador: criador,
      );

      // Aguarda entrega dos eventos no Stream.
      await Future<void>.delayed(Duration.zero);

      expect(ok1, isTrue);
      expect(ok2, isTrue);
      expect(controller.eventos.length, equals(2));

      controller.atualizarBusca('flutter');
      expect(controller.eventosFiltrados.length, equals(1));
      expect(
        controller.eventosFiltrados.first.titulo,
        equals('Workshop Flutter'),
      );

      controller.atualizarBusca('cidadania');
      expect(controller.eventosFiltrados.length, equals(1));
      expect(
        controller.eventosFiltrados.first.titulo,
        equals('Show de Música'),
      );
    });

    test('podeGerenciarEvento libera edição apenas para o criador', () async {
      await controller.criarEvento(
        titulo: 'Palestra Segurança',
        descricao: 'Regras no Firestore',
        dataHora: DateTime(2026, 12, 15, 19, 0),
        endereco: 'Auditório IFPI',
        latitude: -5.089,
        longitude: -42.802,
        criador: criador,
      );
      await Future<void>.delayed(Duration.zero);

      final evento = controller.eventos.first;
      expect(controller.podeGerenciarEvento(evento, 'uid-dono'), isTrue);
      expect(controller.podeGerenciarEvento(evento, 'uid-outro'), isFalse);
      expect(controller.podeGerenciarEvento(evento, null), isFalse);
    });

    test('exclui evento da lista', () async {
      await controller.criarEvento(
        titulo: 'Evento Temporário',
        descricao: 'Será removido no teste',
        dataHora: DateTime(2026, 12, 18, 10, 0),
        endereco: 'Centro',
        latitude: -5.089,
        longitude: -42.802,
        criador: criador,
      );
      await Future<void>.delayed(Duration.zero);
      expect(controller.eventos.length, equals(1));

      final excluiu = await controller.excluirEvento(
        controller.eventos.first.id,
      );
      await Future<void>.delayed(Duration.zero);

      expect(excluiu, isTrue);
      expect(controller.eventos, isEmpty);
    });
  });
}
