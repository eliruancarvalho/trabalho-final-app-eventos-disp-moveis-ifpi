import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:eventos_app/models/evento_model.dart';
import 'package:eventos_app/models/user_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('EventoModel', () {
    final dataEvento = DateTime(2026, 12, 15, 18, 0);
    final criadoEm = DateTime(2026, 12, 7, 10, 0);

    final eventoBase = EventoModel(
      id: 'evt-1',
      titulo: 'Feira de Tecnologia IFPI',
      descricao: 'Apresentação de projetos móveis.',
      dataHora: dataEvento,
      endereco: 'Praça da Liberdade, Teresina - PI',
      latitude: -5.0892,
      longitude: -42.8019,
      criadorId: 'uid-123',
      criadorNome: 'Eli',
      criadoEm: criadoEm,
    );

    test('toMap e fromMap preservam todos os dados com Timestamp', () {
      final mapa = eventoBase.toMap();
      expect(mapa['dataHora'], isA<Timestamp>());
      expect(mapa['criadoEm'], isA<Timestamp>());

      final reconstruido = EventoModel.fromMap(mapa, id: 'evt-1');
      expect(reconstruido.id, equals('evt-1'));
      expect(reconstruido.titulo, equals(eventoBase.titulo));
      expect(reconstruido.descricao, equals(eventoBase.descricao));
      expect(reconstruido.dataHora, equals(dataEvento));
      expect(reconstruido.endereco, equals(eventoBase.endereco));
      expect(reconstruido.latitude, equals(-5.0892));
      expect(reconstruido.longitude, equals(-42.8019));
      expect(reconstruido.criadorId, equals('uid-123'));
      expect(reconstruido.criadorNome, equals('Eli'));
    });

    test('fromMap aceita String ISO-8601 para datas', () {
      final evento = EventoModel.fromMap({
        'titulo': 'Palestra Flutter',
        'descricao': 'Introdução ao Flutter.',
        'dataHora': '2026-12-20T14:30:00.000',
        'endereco': 'Campus Central',
        'latitude': -5.09,
        'longitude': -42.81,
        'criadorId': 'uid-1',
        'criadorNome': 'Maria',
        'criadoEm': '2026-12-07T12:00:00.000',
      }, id: 'evt-2');

      expect(evento.dataHora, equals(DateTime(2026, 12, 20, 14, 30)));
      expect(evento.titulo, equals('Palestra Flutter'));
    });

    test('copyWith altera apenas os campos informados', () {
      final atualizado = eventoBase.copyWith(titulo: 'Novo Título');
      expect(atualizado.titulo, equals('Novo Título'));
      expect(atualizado.endereco, equals(eventoBase.endereco));
      expect(atualizado.criadorId, equals(eventoBase.criadorId));
    });
  });

  group('UserModel', () {
    test('toMap, fromMap e copyWith funcionam corretamente', () {
      const user = UserModel(
        uid: 'u1',
        nome: 'Eli',
        email: 'eli@exemplo.com',
        fotoUrl: 'https://exemplo.com/foto.png',
      );

      final mapa = user.toMap();
      final reconstruido = UserModel.fromMap(mapa);
      expect(reconstruido.uid, equals('u1'));
      expect(reconstruido.nome, equals('Eli'));
      expect(reconstruido.email, equals('eli@exemplo.com'));
      expect(reconstruido.fotoUrl, equals('https://exemplo.com/foto.png'));

      final renomeado = reconstruido.copyWith(nome: 'Eli Silva');
      expect(renomeado.nome, equals('Eli Silva'));
      expect(renomeado.email, equals('eli@exemplo.com'));
    });
  });
}
