import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:provider/provider.dart';

import '../controllers/evento_controller.dart';
import '../controllers/map_controller.dart';
import '../models/evento_model.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';

/// Tela interativa do Google Maps que atende aos 3 requisitos do trabalho:
/// 1. Exibir localizações (GPS do usuário + marcadores de eventos).
/// 2. Buscar endereços (barra superior com Geocoding API).
/// 3. Calcular rotas (polyline, distância e duração estimada).
class MapView extends StatefulWidget {
  const MapView({super.key});

  @override
  State<MapView> createState() => _MapViewState();
}

class _MapViewState extends State<MapView> {
  final _buscaController = TextEditingController();
  GoogleMapController? _googleMapController;
  String? _ultimoEventoFocadoId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final mapController = context.read<MapController>();
      if (mapController.localizacaoAtual == null) {
        _centralizarNoUsuario();
      }
    });
  }

  @override
  void dispose() {
    _buscaController.dispose();
    _googleMapController?.dispose();
    super.dispose();
  }

  Future<void> _centralizarNoUsuario() async {
    final mapController = context.read<MapController>();
    final posicao = await mapController.carregarLocalizacaoAtual();

    if (!mounted) return;
    if (posicao != null) {
      await _googleMapController?.animateCamera(
        CameraUpdate.newLatLngZoom(posicao, 15),
      );
    } else if (mapController.mensagemErro != null) {
      _mostrarMensagem(mapController.mensagemErro!, erro: true);
    }
  }

  Future<void> _buscarEndereco() async {
    final consulta = _buscaController.text.trim();
    if (consulta.isEmpty) return;

    FocusScope.of(context).unfocus();
    final mapController = context.read<MapController>();
    final resultado = await mapController.buscarEndereco(consulta);

    if (!mounted) return;
    if (resultado != null) {
      await _googleMapController?.animateCamera(
        CameraUpdate.newLatLngZoom(resultado.latLng, 16),
      );
    } else if (mapController.mensagemErro != null) {
      _mostrarMensagem(mapController.mensagemErro!, erro: true);
    }
  }

  Future<void> _tracarRotaParaEvento(EventoModel evento) async {
    final mapController = context.read<MapController>();
    final sucesso = await mapController.tracarRotaParaEvento(evento);

    if (!mounted) return;
    if (sucesso && mapController.rotaAtual != null) {
      await _ajustarCameraParaRota(mapController.rotaAtual!.pontos);
    } else if (mapController.mensagemErro != null) {
      _mostrarMensagem(mapController.mensagemErro!, erro: true);
    }
  }

  Future<void> _tracarRotaParaEnderecoBuscado() async {
    final mapController = context.read<MapController>();
    final endereco = mapController.enderecoBuscado;
    if (endereco == null) return;

    final sucesso = await mapController.tracarRotaParaDestino(
      destino: endereco.latLng,
      enderecoDestino: endereco.enderecoFormatado,
    );

    if (!mounted) return;
    if (sucesso && mapController.rotaAtual != null) {
      await _ajustarCameraParaRota(mapController.rotaAtual!.pontos);
    } else if (mapController.mensagemErro != null) {
      _mostrarMensagem(mapController.mensagemErro!, erro: true);
    }
  }

  /// Calcula a área que engloba todos os pontos da rota e enquadra o mapa.
  Future<void> _ajustarCameraParaRota(List<LatLng> pontos) async {
    if (pontos.isEmpty || _googleMapController == null) return;

    var minLat = pontos.first.latitude;
    var maxLat = pontos.first.latitude;
    var minLng = pontos.first.longitude;
    var maxLng = pontos.first.longitude;

    for (final ponto in pontos) {
      minLat = math.min(minLat, ponto.latitude);
      maxLat = math.max(maxLat, ponto.latitude);
      minLng = math.min(minLng, ponto.longitude);
      maxLng = math.max(maxLng, ponto.longitude);
    }

    final bounds = LatLngBounds(
      southwest: LatLng(minLat, minLng),
      northeast: LatLng(maxLat, maxLng),
    );

    await _googleMapController!.animateCamera(
      CameraUpdate.newLatLngBounds(bounds, 72),
    );
  }

  void _mostrarMensagem(String mensagem, {bool erro = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: erro ? AppTheme.errorColor : AppTheme.secondaryColor,
      ),
    );
  }

  Set<Marker> _construirMarcadores(
    List<EventoModel> eventos,
    MapController mapController,
  ) {
    final markers = <Marker>{};

    for (final evento in eventos) {
      markers.add(
        Marker(
          markerId: MarkerId('evento_${evento.id}'),
          position: LatLng(evento.latitude, evento.longitude),
          infoWindow: InfoWindow(
            title: evento.titulo,
            snippet: Formatters.formatarDataHora(evento.dataHora),
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure,
          ),
          onTap: () => mapController.selecionarEvento(evento),
        ),
      );
    }

    final enderecoBuscado = mapController.enderecoBuscado;
    if (enderecoBuscado != null) {
      markers.add(
        Marker(
          markerId: const MarkerId('endereco_buscado'),
          position: enderecoBuscado.latLng,
          infoWindow: InfoWindow(
            title: 'Endereço buscado',
            snippet: enderecoBuscado.enderecoFormatado,
          ),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
        ),
      );
    }

    return markers;
  }

  Set<Polyline> _construirPolylines(MapController mapController) {
    final rota = mapController.rotaAtual;
    if (rota == null || rota.pontos.isEmpty) {
      return const {};
    }

    return {
      Polyline(
        polylineId: const PolylineId('rota_ativa'),
        color: AppTheme.primaryColor,
        width: 5,
        points: rota.pontos,
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final eventos = context.watch<EventoController>().eventos;
    final mapController = context.watch<MapController>();

    // Quando o usuário seleciona um evento a partir da lista e muda para o mapa,
    // move a câmera automaticamente até ele.
    final eventoSelecionado = mapController.eventoSelecionado;
    if (eventoSelecionado != null &&
        eventoSelecionado.id != _ultimoEventoFocadoId &&
        _googleMapController != null) {
      _ultimoEventoFocadoId = eventoSelecionado.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _googleMapController?.animateCamera(
          CameraUpdate.newLatLngZoom(
            LatLng(eventoSelecionado.latitude, eventoSelecionado.longitude),
            15,
          ),
        );
      });
    }

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: mapController.posicaoCameraInicial,
            zoom: 13,
          ),
          myLocationEnabled: mapController.localizacaoAtual != null,
          myLocationButtonEnabled: false,
          zoomControlsEnabled: false,
          markers: _construirMarcadores(eventos, mapController),
          polylines: _construirPolylines(mapController),
          onMapCreated: (controller) {
            _googleMapController = controller;
            if (eventoSelecionado != null) {
              _ultimoEventoFocadoId = eventoSelecionado.id;
              controller.animateCamera(
                CameraUpdate.newLatLngZoom(
                  LatLng(
                    eventoSelecionado.latitude,
                    eventoSelecionado.longitude,
                  ),
                  15,
                ),
              );
            }
          },
          onTap: (_) {
            if (mapController.eventoSelecionado != null) {
              mapController.selecionarEvento(null);
            }
          },
        ),

        // Barra flutuante de busca de endereços
        Positioned(
          top: 12,
          left: 16,
          right: 16,
          child: Material(
            elevation: 3,
            borderRadius: BorderRadius.circular(14),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _buscaController,
                    textInputAction: TextInputAction.search,
                    onChanged: (_) => setState(() {}),
                    onSubmitted: (_) => _buscarEndereco(),
                    decoration: const InputDecoration(
                      hintText: 'Buscar endereço no mapa...',
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      prefixIcon: Icon(Icons.search_rounded),
                      contentPadding: EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                if (mapController.carregandoBusca)
                  const Padding(
                    padding: EdgeInsets.only(right: 14),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                else ...[
                  if (_buscaController.text.isNotEmpty ||
                      mapController.enderecoBuscado != null)
                    IconButton(
                      tooltip: 'Limpar busca',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _buscaController.clear();
                        mapController.limparBusca();
                        setState(() {});
                      },
                    ),
                  IconButton(
                    tooltip: 'Pesquisar endereço',
                    icon: const Icon(
                      Icons.arrow_forward_rounded,
                      color: AppTheme.primaryColor,
                    ),
                    onPressed: _buscarEndereco,
                  ),
                ],
              ],
            ),
          ),
        ),

        // Botão para centralizar na localização atual (GPS)
        Positioned(
          right: 16,
          bottom:
              (eventoSelecionado != null ||
                  mapController.enderecoBuscado != null)
              ? 210
              : 24,
          child: FloatingActionButton.small(
            heroTag: 'btn_minha_localizacao',
            tooltip: 'Minha localização',
            backgroundColor: Colors.white,
            foregroundColor: AppTheme.primaryColor,
            onPressed: mapController.carregandoLocalizacao
                ? null
                : _centralizarNoUsuario,
            child: mapController.carregandoLocalizacao
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location_rounded),
          ),
        ),

        // Card inferior de detalhes do evento selecionado ou endereço buscado
        if (eventoSelecionado != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: _EventoMapCard(
              evento: eventoSelecionado,
              mapController: mapController,
              onTracarRota: () => _tracarRotaParaEvento(eventoSelecionado),
              onFechar: () {
                _ultimoEventoFocadoId = null;
                mapController.selecionarEvento(null);
              },
            ),
          )
        else if (mapController.enderecoBuscado != null)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16,
            child: _EnderecoBuscadoCard(
              mapController: mapController,
              onTracarRota: _tracarRotaParaEnderecoBuscado,
              onFechar: () {
                _buscaController.clear();
                mapController.limparBusca();
              },
            ),
          ),
      ],
    );
  }
}

class _EventoMapCard extends StatelessWidget {
  final EventoModel evento;
  final MapController mapController;
  final VoidCallback onTracarRota;
  final VoidCallback onFechar;

  const _EventoMapCard({
    required this.evento,
    required this.mapController,
    required this.onTracarRota,
    required this.onFechar,
  });

  @override
  Widget build(BuildContext context) {
    final rota = mapController.rotaAtual;

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    evento.titulo,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Fechar detalhes',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: onFechar,
                ),
              ],
            ),
            Text(
              Formatters.formatarDataHora(evento.dataHora),
              style: const TextStyle(
                color: AppTheme.primaryColor,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              evento.endereco,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
            if (rota != null) ...[
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  Chip(
                    avatar: const Icon(Icons.directions_car_outlined, size: 16),
                    label: Text(rota.distanciaTexto),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    avatar: const Icon(Icons.timer_outlined, size: 16),
                    label: Text(rota.duracaoTexto),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: mapController.carregandoRota
                        ? null
                        : onTracarRota,
                    icon: mapController.carregandoRota
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.directions_rounded),
                    label: Text(
                      mapController.carregandoRota
                          ? 'Calculando rota...'
                          : 'Traçar rota',
                    ),
                  ),
                ),
                if (rota != null) ...[
                  const SizedBox(width: 8),
                  IconButton.outlined(
                    tooltip: 'Limpar rota',
                    onPressed: mapController.limparRota,
                    icon: const Icon(Icons.clear_all_rounded),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _EnderecoBuscadoCard extends StatelessWidget {
  final MapController mapController;
  final VoidCallback onTracarRota;
  final VoidCallback onFechar;

  const _EnderecoBuscadoCard({
    required this.mapController,
    required this.onTracarRota,
    required this.onFechar,
  });

  @override
  Widget build(BuildContext context) {
    final endereco = mapController.enderecoBuscado!;
    final rota = mapController.rotaAtual;

    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.place_rounded, color: AppTheme.secondaryColor),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Local encontrado',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Fechar local encontrado',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.close_rounded),
                  onPressed: onFechar,
                ),
              ],
            ),
            Text(
              endereco.enderecoFormatado,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
            if (rota != null) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  Chip(
                    avatar: const Icon(Icons.directions_car_outlined, size: 16),
                    label: Text(rota.distanciaTexto),
                    visualDensity: VisualDensity.compact,
                  ),
                  Chip(
                    avatar: const Icon(Icons.timer_outlined, size: 16),
                    label: Text(rota.duracaoTexto),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: mapController.carregandoRota ? null : onTracarRota,
              icon: mapController.carregandoRota
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.directions_rounded),
              label: Text(
                mapController.carregandoRota
                    ? 'Calculando rota...'
                    : 'Traçar rota até aqui',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
