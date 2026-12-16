import 'dart:convert';

import 'package:flutter_polyline_points/flutter_polyline_points.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../models/route_info_model.dart';
import '../utils/app_constants.dart';

/// Serviço responsável pela integração com GPS ([Geolocator]) e APIs do Google Maps:
/// 1. Obter a localização atual do usuário.
/// 2. Buscar endereços (Geocoding API).
/// 3. Calcular rotas entre origem e destino (Directions API com fallback para Routes API v2).
class MapsService {
  final http.Client _httpClient;
  final String _apiKey;

  MapsService({http.Client? httpClient, String? apiKey})
    : _httpClient = httpClient ?? http.Client(),
      _apiKey = apiKey ?? AppConstants.googleMapsApiKey;

  /// Solicita permissão se necessário e retorna a posição atual do dispositivo.
  Future<LatLng> obterLocalizacaoAtual() async {
    final servicoAtivo = await Geolocator.isLocationServiceEnabled();
    if (!servicoAtivo) {
      throw Exception(
        'O GPS está desativado. Ative a localização do aparelho.',
      );
    }

    var permissao = await Geolocator.checkPermission();
    if (permissao == LocationPermission.denied) {
      permissao = await Geolocator.requestPermission();
      if (permissao == LocationPermission.denied) {
        throw Exception('Permissão de localização negada.');
      }
    }

    if (permissao == LocationPermission.deniedForever) {
      throw Exception(
        'Permissão de localização bloqueada permanentemente nas configurações do aparelho.',
      );
    }

    final posicao = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );

    return LatLng(posicao.latitude, posicao.longitude);
  }

  /// Valida se a chave da API do Google Maps foi injetada antes da requisição.
  void _garantirChaveApiConfigurada() {
    if (_apiKey.trim().isEmpty) {
      throw Exception(
        'Chave da API do Google Maps não configurada. Execute o app com '
        '--dart-define-from-file=env.json ou --dart-define=GOOGLE_MAPS_API_KEY=SUA_CHAVE.',
      );
    }
  }

  /// Converte um endereço em texto (ex.: "IFPI Teresina Central") em coordenadas
  /// usando a Google Geocoding API.
  Future<AddressResultModel> buscarEndereco(String consulta) async {
    _garantirChaveApiConfigurada();
    final texto = consulta.trim();
    if (texto.isEmpty) {
      throw Exception('Digite um endereço para buscar.');
    }

    final uri = Uri.https('maps.googleapis.com', '/maps/api/geocode/json', {
      'address': texto,
      'language': 'pt-BR',
      'region': 'br',
      'key': _apiKey,
    });

    final response = await _httpClient.get(uri);
    if (response.statusCode != 200) {
      throw Exception('Erro ao consultar o serviço de endereços.');
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final status = data['status'] as String? ?? 'UNKNOWN_ERROR';

    if (status == 'ZERO_RESULTS') {
      throw Exception('Endereço não encontrado. Tente ser mais específico.');
    }
    if (status != 'OK') {
      final msg = data['error_message'] as String?;
      throw Exception(
        msg != null
            ? 'Erro na busca de endereço ($status): $msg'
            : 'Não foi possível buscar o endereço ($status). Verifique se a Geocoding API está ativada.',
      );
    }

    final results = data['results'] as List<dynamic>;
    final primeiro = results.first as Map<String, dynamic>;
    final geometry = primeiro['geometry'] as Map<String, dynamic>;
    final location = geometry['location'] as Map<String, dynamic>;

    return AddressResultModel(
      enderecoFormatado: primeiro['formatted_address'] as String? ?? texto,
      latitude: (location['lat'] as num).toDouble(),
      longitude: (location['lng'] as num).toDouble(),
    );
  }

  /// Calcula a rota entre [origem] e [destino] retornando os pontos da linha
  /// (polyline), distância e duração estimada.
  ///
  /// Tenta primeiro a **Directions API**; caso não esteja habilitada no projeto
  /// Google Cloud, faz fallback automático para a **Routes API v2**.
  Future<RouteInfoModel> calcularRota({
    required LatLng origem,
    required LatLng destino,
    String enderecoDestino = '',
  }) async {
    _garantirChaveApiConfigurada();
    final uri = Uri.https('maps.googleapis.com', '/maps/api/directions/json', {
      'origin': '${origem.latitude},${origem.longitude}',
      'destination': '${destino.latitude},${destino.longitude}',
      'mode': 'driving',
      'language': 'pt-BR',
      'key': _apiKey,
    });

    final response = await _httpClient.get(uri);
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final status = data['status'] as String? ?? '';

      if (status == 'OK') {
        final routes = data['routes'] as List<dynamic>;
        if (routes.isNotEmpty) {
          final rota = routes.first as Map<String, dynamic>;
          final legs = rota['legs'] as List<dynamic>;
          final leg = legs.first as Map<String, dynamic>;
          final overviewPolyline =
              rota['overview_polyline'] as Map<String, dynamic>;
          final encoded = overviewPolyline['points'] as String;

          final pontos = PolylinePoints.decodePolyline(encoded)
              .map((p) => LatLng(p.latitude, p.longitude))
              .toList();

          final distancia =
              (leg['distance'] as Map<String, dynamic>)['text'] as String? ??
              '';
          final duracao =
              (leg['duration'] as Map<String, dynamic>)['text'] as String? ??
              '';
          final destinoFinal = enderecoDestino.isNotEmpty
              ? enderecoDestino
              : (leg['end_address'] as String? ?? '');

          return RouteInfoModel(
            pontos: pontos,
            distanciaTexto: distancia,
            duracaoTexto: duracao,
            enderecoDestino: destinoFinal,
          );
        }
      }

      // Se a Directions API legada não estiver habilitada, tenta a Routes API v2.
      if (status == 'REQUEST_DENIED') {
        return _calcularRotaV2(
          origem: origem,
          destino: destino,
          enderecoDestino: enderecoDestino,
        );
      }

      if (status == 'ZERO_RESULTS') {
        throw Exception('Não foi encontrada nenhuma rota até este local.');
      }
    }

    return _calcularRotaV2(
      origem: origem,
      destino: destino,
      enderecoDestino: enderecoDestino,
    );
  }

  /// Fallback usando a Google Routes API v2 (`directions/v2:computeRoutes`).
  Future<RouteInfoModel> _calcularRotaV2({
    required LatLng origem,
    required LatLng destino,
    required String enderecoDestino,
  }) async {
    final uri = Uri.https(
      'routes.googleapis.com',
      '/directions/v2:computeRoutes',
    );

    final body = jsonEncode({
      'origin': {
        'location': {
          'latLng': {
            'latitude': origem.latitude,
            'longitude': origem.longitude,
          },
        },
      },
      'destination': {
        'location': {
          'latLng': {
            'latitude': destino.latitude,
            'longitude': destino.longitude,
          },
        },
      },
      'travelMode': 'DRIVE',
      'languageCode': 'pt-BR',
      'units': 'METRIC',
    });

    final response = await _httpClient.post(
      uri,
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': _apiKey,
        'X-Goog-FieldMask': 'routes.distanceMeters,routes.duration,routes.polyline.encodedPolyline',
      },
      body: body,
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Não foi possível calcular a rota. Verifique se a Directions API ou Routes API está ativada no Google Cloud.',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    final routes = data['routes'] as List<dynamic>?;
    if (routes == null || routes.isEmpty) {
      throw Exception('Nenhuma rota encontrada para este destino.');
    }

    final rota = routes.first as Map<String, dynamic>;
    final polyline = rota['polyline'] as Map<String, dynamic>;
    final encoded = polyline['encodedPolyline'] as String;
    final pontos = PolylinePoints.decodePolyline(encoded)
        .map((p) => LatLng(p.latitude, p.longitude))
        .toList();

    final metros = (rota['distanceMeters'] as num?)?.toDouble() ?? 0;
    final distanciaTexto = metros >= 1000
        ? '${(metros / 1000).toStringAsFixed(1).replaceAll('.', ',')} km'
        : '${metros.round()} m';

    final duracaoRaw = rota['duration'] as String? ?? '0s';
    final segundos = int.tryParse(duracaoRaw.replaceAll('s', '')) ?? 0;
    final minutos = (segundos / 60).ceil();
    final duracaoTexto = minutos >= 60
        ? '${minutos ~/ 60} h ${minutos % 60} min'
        : '$minutos min';

    return RouteInfoModel(
      pontos: pontos,
      distanciaTexto: distanciaTexto,
      duracaoTexto: duracaoTexto,
      enderecoDestino: enderecoDestino,
    );
  }
}
