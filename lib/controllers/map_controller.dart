import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../models/evento_model.dart';
import '../models/route_info_model.dart';
import '../services/maps_service.dart';
import '../utils/app_constants.dart';

/// Controlador responsável pelo estado do mapa interativo:
/// - Localização atual do usuário via GPS
/// - Busca de endereços (Geocoding)
/// - Seleção de eventos no mapa
/// - Cálculo e exibição de rotas (polylines, distância e tempo estimado)
class MapController extends ChangeNotifier {
  final MapsService _mapsService;

  LatLng? _localizacaoAtual;
  AddressResultModel? _enderecoBuscado;
  RouteInfoModel? _rotaAtual;
  EventoModel? _eventoSelecionado;

  bool _carregandoLocalizacao = false;
  bool _carregandoBusca = false;
  bool _carregandoRota = false;
  String? _mensagemErro;

  MapController({MapsService? mapsService})
    : _mapsService = mapsService ?? MapsService();

  /// Coordenada atual do GPS (ou `null` antes da primeira leitura).
  LatLng? get localizacaoAtual => _localizacaoAtual;

  /// Posição inicial usada para centralizar a câmera do Google Maps.
  LatLng get posicaoCameraInicial =>
      _localizacaoAtual ?? AppConstants.localizacaoPadrao;

  AddressResultModel? get enderecoBuscado => _enderecoBuscado;
  RouteInfoModel? get rotaAtual => _rotaAtual;
  EventoModel? get eventoSelecionado => _eventoSelecionado;

  bool get carregandoLocalizacao => _carregandoLocalizacao;
  bool get carregandoBusca => _carregandoBusca;
  bool get carregandoRota => _carregandoRota;
  String? get mensagemErro => _mensagemErro;

  /// Obtém a localização atual do dispositivo usando o GPS.
  Future<LatLng?> carregarLocalizacaoAtual() async {
    _carregandoLocalizacao = true;
    _mensagemErro = null;
    notifyListeners();

    try {
      _localizacaoAtual = await _mapsService.obterLocalizacaoAtual();
      return _localizacaoAtual;
    } catch (e) {
      _mensagemErro = _extrairMensagemErro(e);
      return null;
    } finally {
      _carregandoLocalizacao = false;
      notifyListeners();
    }
  }

  /// Busca um endereço em texto e converte em coordenadas.
  ///
  /// Quando [atualizarNoMapa] é `true` (padrão), exibe o marcador do endereço
  /// buscado na aba do mapa; quando `false` (ex.: validação no formulário de
  /// evento), apenas retorna o resultado sem alterar o estado visual do mapa.
  Future<AddressResultModel?> buscarEndereco(
    String consulta, {
    bool atualizarNoMapa = true,
  }) async {
    _carregandoBusca = true;
    _mensagemErro = null;
    notifyListeners();

    try {
      final resultado = await _mapsService.buscarEndereco(consulta);
      if (atualizarNoMapa) {
        _enderecoBuscado = resultado;
        _eventoSelecionado = null;
        _rotaAtual = null;
      }
      return resultado;
    } catch (e) {
      _mensagemErro = _extrairMensagemErro(e);
      return null;
    } finally {
      _carregandoBusca = false;
      notifyListeners();
    }
  }

  /// Seleciona um evento no mapa para exibir seus detalhes e permitir traçar rota.
  void selecionarEvento(EventoModel? evento) {
    _eventoSelecionado = evento;
    if (evento == null) {
      _rotaAtual = null;
    }
    notifyListeners();
  }

  /// Calcula a rota entre a localização atual do usuário e um evento selecionado.
  Future<bool> tracarRotaParaEvento(EventoModel evento) async {
    _eventoSelecionado = evento;
    return tracarRotaParaDestino(
      destino: LatLng(evento.latitude, evento.longitude),
      enderecoDestino: evento.endereco,
    );
  }

  /// Calcula a rota entre a posição atual do usuário e qualquer [destino].
  Future<bool> tracarRotaParaDestino({
    required LatLng destino,
    required String enderecoDestino,
  }) async {
    _carregandoRota = true;
    _mensagemErro = null;
    notifyListeners();

    try {
      // Se ainda não temos a posição do usuário, solicita o GPS automaticamente.
      final origem =
          _localizacaoAtual ?? await _mapsService.obterLocalizacaoAtual();
      _localizacaoAtual = origem;

      _rotaAtual = await _mapsService.calcularRota(
        origem: origem,
        destino: destino,
        enderecoDestino: enderecoDestino,
      );
      return true;
    } catch (e) {
      _mensagemErro = _extrairMensagemErro(e);
      return false;
    } finally {
      _carregandoRota = false;
      notifyListeners();
    }
  }

  /// Limpa a rota traçada no mapa.
  void limparRota() {
    _rotaAtual = null;
    notifyListeners();
  }

  /// Limpa o marcador da busca de endereço e a rota atual.
  void limparBusca() {
    _enderecoBuscado = null;
    _rotaAtual = null;
    notifyListeners();
  }

  /// Limpa todo o estado transitório do mapa (ex.: ao encerrar a sessão).
  void limparEstado() {
    _enderecoBuscado = null;
    _rotaAtual = null;
    _eventoSelecionado = null;
    _mensagemErro = null;
    notifyListeners();
  }

  /// Limpa a última mensagem de erro.
  void limparErro() {
    if (_mensagemErro != null) {
      _mensagemErro = null;
      notifyListeners();
    }
  }

  String _extrairMensagemErro(Object erro) {
    return erro.toString().replaceFirst('Exception: ', '');
  }
}
