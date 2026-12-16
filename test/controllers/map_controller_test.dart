import 'package:eventos_app/controllers/map_controller.dart';
import 'package:eventos_app/models/evento_model.dart';
import 'package:eventos_app/models/route_info_model.dart';
import 'package:eventos_app/services/maps_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class _FakeMapsService implements MapsService {
  @override
  Future<AddressResultModel> buscarEndereco(String consulta) async {
    return AddressResultModel(
      enderecoFormatado: 'Resultado: $consulta',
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
    return RouteInfoModel(
      pontos: [origem, destino],
      distanciaTexto: '3,2 km',
      duracaoTexto: '9 min',
      enderecoDestino: enderecoDestino,
    );
  }

  @override
  Future<LatLng> obterLocalizacaoAtual() async =>
      const LatLng(-5.0900, -42.8000);
}

void main() {
  group('MapController', () {
    late MapController controller;

    final eventoExemplo = EventoModel(
      id: 'evt-1',
      titulo: 'Feira de Tecnologia',
      descricao: 'Evento acadêmico',
      dataHora: DateTime(2026, 12, 15, 18, 0),
      endereco: 'IFPI Central, Teresina - PI',
      latitude: -5.0892,
      longitude: -42.8019,
      criadorId: 'uid-1',
      criadorNome: 'Eli',
      criadoEm: DateTime(2026, 12, 7),
    );

    setUp(() {
      controller = MapController(mapsService: _FakeMapsService());
    });

    test('buscarEndereco com atualizarNoMapa=false nao altera o marcador nem a selecao do mapa', () async {
      controller.selecionarEvento(eventoExemplo);

      final resultado = await controller.buscarEndereco(
        'Av. Frei Serafim',
        atualizarNoMapa: false,
      );

      expect(resultado, isNotNull);
      expect(
        resultado!.enderecoFormatado,
        equals('Resultado: Av. Frei Serafim'),
      );
      expect(controller.enderecoBuscado, isNull);
      expect(controller.eventoSelecionado, equals(eventoExemplo));
    });

    test('buscarEndereco com atualizarNoMapa=true atualiza enderecoBuscado e limpa selecao', () async {
      controller.selecionarEvento(eventoExemplo);

      final resultado = await controller.buscarEndereco('Parque da Cidadania');

      expect(resultado, isNotNull);
      expect(controller.enderecoBuscado, equals(resultado));
      expect(controller.eventoSelecionado, isNull);
      expect(controller.rotaAtual, isNull);
    });

    test('limparEstado reseta evento selecionado, busca e rota', () async {
      await controller.tracarRotaParaEvento(eventoExemplo);
      expect(controller.eventoSelecionado, isNotNull);
      expect(controller.rotaAtual, isNotNull);

      controller.limparEstado();

      expect(controller.eventoSelecionado, isNull);
      expect(controller.enderecoBuscado, isNull);
      expect(controller.rotaAtual, isNull);
      expect(controller.mensagemErro, isNull);
    });
  });

  group('MapsService', () {
    test(
      'falha com mensagem clara quando a chave da API nao foi configurada',
      () {
        final service = MapsService(apiKey: '');

        expect(
          () => service.buscarEndereco('Teresina - PI'),
          throwsA(
            isA<Exception>().having(
              (e) => e.toString(),
              'message',
              contains('Chave da API do Google Maps não configurada'),
            ),
          ),
        );
      },
    );
  });
}
