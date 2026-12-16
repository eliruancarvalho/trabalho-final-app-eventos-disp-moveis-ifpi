import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Modelo que representa o resultado de um cálculo de rota no Google Maps.
///
/// Agrupa os pontos da linha (polyline), a distância e a duração estimada
/// para exibição limpa na tela do mapa.
class RouteInfoModel {
  final List<LatLng> pontos;
  final String distanciaTexto;
  final String duracaoTexto;
  final String enderecoDestino;

  const RouteInfoModel({
    required this.pontos,
    required this.distanciaTexto,
    required this.duracaoTexto,
    required this.enderecoDestino,
  });
}

/// Modelo que representa um endereço encontrado pela busca de geocodificação.
class AddressResultModel {
  final String enderecoFormatado;
  final double latitude;
  final double longitude;

  const AddressResultModel({
    required this.enderecoFormatado,
    required this.latitude,
    required this.longitude,
  });

  LatLng get latLng => LatLng(latitude, longitude);
}
