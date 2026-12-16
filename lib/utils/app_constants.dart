import 'package:google_maps_flutter/google_maps_flutter.dart';

/// Constantes globais do aplicativo.
class AppConstants {
  AppConstants._();

  /// Nomes das coleções no Cloud Firestore.
  static const String usuariosCollection = 'usuarios';
  static const String eventosCollection = 'eventos';

  /// Localização inicial padrão do mapa (Teresina - PI) caso o GPS
  /// ainda não esteja disponível ou a permissão não tenha sido concedida.
  static const LatLng localizacaoPadrao = LatLng(-5.0892, -42.8019);

  /// Chave da API do Google Maps usada nas requisições HTTP de
  /// Geocoding (buscar endereços) e Directions/Routes (calcular rotas).
  ///
  /// Deve ser injetada em tempo de execução/compilação via
  /// `--dart-define-from-file=env.json` ou
  /// `--dart-define=GOOGLE_MAPS_API_KEY=SUA_CHAVE`, mantendo o segredo
  /// fora do repositório público.
  static const String googleMapsApiKey = String.fromEnvironment(
    'GOOGLE_MAPS_API_KEY',
    defaultValue: '',
  );

  /// Web Client ID do projeto Firebase (`client_type: 3` em google-services.json),
  /// utilizado pelo pacote `google_sign_in` v7 para gerar o `idToken` no Android.
  static const String googleServerClientId =
      '517811365062-s7c1na0opi9q256fafcuqaac2thb347f.apps.googleusercontent.com';
}
