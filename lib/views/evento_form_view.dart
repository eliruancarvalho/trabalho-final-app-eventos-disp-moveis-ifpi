import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/evento_controller.dart';
import '../controllers/map_controller.dart';
import '../models/evento_model.dart';
import '../utils/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';

/// Formulário para criação e edição de eventos.
///
/// Integra a busca de endereços da API do Google Maps para converter o endereço
/// digitado em coordenadas geográficas (`latitude` e `longitude`) salvas no Firestore.
class EventoFormView extends StatefulWidget {
  final EventoModel? eventoParaEditar;

  const EventoFormView({super.key, this.eventoParaEditar});

  bool get isEdicao => eventoParaEditar != null;

  @override
  State<EventoFormView> createState() => _EventoFormViewState();
}

class _EventoFormViewState extends State<EventoFormView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tituloController;
  late final TextEditingController _descricaoController;
  late final TextEditingController _enderecoController;

  late DateTime _dataHora;
  double? _latitude;
  double? _longitude;
  bool _localizacaoConfirmada = false;

  @override
  void initState() {
    super.initState();
    final evento = widget.eventoParaEditar;
    _tituloController = TextEditingController(text: evento?.titulo ?? '');
    _descricaoController = TextEditingController(text: evento?.descricao ?? '');
    _enderecoController = TextEditingController(text: evento?.endereco ?? '');
    _dataHora = evento?.dataHora ?? DateTime.now().add(const Duration(days: 1));
    _latitude = evento?.latitude;
    _longitude = evento?.longitude;
    _localizacaoConfirmada = evento != null;
  }

  @override
  void dispose() {
    _tituloController.dispose();
    _descricaoController.dispose();
    _enderecoController.dispose();
    super.dispose();
  }

  Future<void> _selecionarData() async {
    final selecionada = await showDatePicker(
      context: context,
      initialDate: _dataHora,
      firstDate: DateTime(2024),
      lastDate: DateTime(2035),
    );
    if (selecionada != null) {
      setState(() {
        _dataHora = DateTime(
          selecionada.year,
          selecionada.month,
          selecionada.day,
          _dataHora.hour,
          _dataHora.minute,
        );
      });
    }
  }

  Future<void> _selecionarHora() async {
    final selecionada = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dataHora),
    );
    if (selecionada != null) {
      setState(() {
        _dataHora = DateTime(
          _dataHora.year,
          _dataHora.month,
          _dataHora.day,
          selecionada.hour,
          selecionada.minute,
        );
      });
    }
  }

  Future<void> _buscarEnderecoNoMapa() async {
    final consulta = _enderecoController.text.trim();
    if (consulta.isEmpty) {
      _mostrarMensagem(
        'Digite um endereço para localizar no mapa.',
        erro: true,
      );
      return;
    }

    final mapController = context.read<MapController>();
    final resultado = await mapController.buscarEndereco(
      consulta,
      atualizarNoMapa: false,
    );

    if (!mounted) return;

    if (resultado != null) {
      setState(() {
        _enderecoController.text = resultado.enderecoFormatado;
        _latitude = resultado.latitude;
        _longitude = resultado.longitude;
        _localizacaoConfirmada = true;
      });
      _mostrarMensagem('Endereço localizado com sucesso!');
    } else if (mapController.mensagemErro != null) {
      _mostrarMensagem(mapController.mensagemErro!, erro: true);
    }
  }

  Future<void> _salvar() async {
    if (!_formKey.currentState!.validate()) return;

    // Se o usuário digitou o endereço mas ainda não clicou em "Localizar",
    // tenta geocodificar automaticamente antes de salvar.
    if (!_localizacaoConfirmada || _latitude == null || _longitude == null) {
      await _buscarEnderecoNoMapa();
      if (!_localizacaoConfirmada || _latitude == null || _longitude == null) {
        return;
      }
    }

    if (!mounted) return;
    final authController = context.read<AuthController>();
    final eventoController = context.read<EventoController>();
    final usuario = authController.usuarioLogado;

    if (usuario == null) {
      _mostrarMensagem('Sessão expirada. Faça login novamente.', erro: true);
      return;
    }

    bool sucesso;
    if (widget.isEdicao) {
      final atualizado = widget.eventoParaEditar!.copyWith(
        titulo: _tituloController.text.trim(),
        descricao: _descricaoController.text.trim(),
        dataHora: _dataHora,
        endereco: _enderecoController.text.trim(),
        latitude: _latitude!,
        longitude: _longitude!,
      );
      sucesso = await eventoController.atualizarEvento(atualizado);
    } else {
      sucesso = await eventoController.criarEvento(
        titulo: _tituloController.text,
        descricao: _descricaoController.text,
        dataHora: _dataHora,
        endereco: _enderecoController.text,
        latitude: _latitude!,
        longitude: _longitude!,
        criador: usuario,
      );
    }

    if (!mounted) return;

    if (sucesso) {
      _mostrarMensagem(
        widget.isEdicao
            ? 'Evento atualizado com sucesso!'
            : 'Evento criado com sucesso!',
      );
      Navigator.of(context).pop();
    } else if (eventoController.mensagemErro != null) {
      _mostrarMensagem(eventoController.mensagemErro!, erro: true);
    }
  }

  void _mostrarMensagem(String mensagem, {bool erro = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: erro ? AppTheme.errorColor : AppTheme.secondaryColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final salvando = context.watch<EventoController>().salvando;
    final buscandoEndereco = context.watch<MapController>().carregandoBusca;
    final ocupado = salvando || buscandoEndereco;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEdicao ? 'Editar evento' : 'Novo evento'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextFormField(
                      controller: _tituloController,
                      enabled: !ocupado,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Título do evento',
                        hintText: 'Ex.: Feira de Tecnologia IFPI',
                        prefixIcon: Icon(Icons.title_rounded),
                      ),
                      validator: (v) =>
                          Validators.validarCampoObrigatorio(v, 'o título'),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _descricaoController,
                      enabled: !ocupado,
                      maxLines: 3,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Descrição',
                        hintText: 'Conte brevemente sobre o evento...',
                        alignLabelWithHint: true,
                        prefixIcon: Padding(
                          padding: EdgeInsets.only(bottom: 44),
                          child: Icon(Icons.notes_rounded),
                        ),
                      ),
                      validator: (v) =>
                          Validators.validarCampoObrigatorio(v, 'a descrição'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Semantics(
                            button: true,
                            label: 'Selecionar data do evento',
                            child: OutlinedButton.icon(
                              onPressed: ocupado ? null : _selecionarData,
                              icon: const Icon(Icons.calendar_today_outlined),
                              label: Text(Formatters.formatarData(_dataHora)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Semantics(
                            button: true,
                            label: 'Selecionar horário do evento',
                            child: OutlinedButton.icon(
                              onPressed: ocupado ? null : _selecionarHora,
                              icon: const Icon(Icons.schedule_outlined),
                              label: Text(Formatters.formatarHora(_dataHora)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _enderecoController,
                      enabled: !ocupado,
                      onChanged: (_) {
                        if (_localizacaoConfirmada) {
                          setState(() => _localizacaoConfirmada = false);
                        }
                      },
                      decoration: const InputDecoration(
                        labelText: 'Endereço do evento',
                        hintText: 'Ex.: Av. Frei Serafim, Teresina - PI',
                        prefixIcon: Icon(Icons.location_on_outlined),
                      ),
                      validator: (v) =>
                          Validators.validarCampoObrigatorio(v, 'o endereço'),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: ocupado ? null : _buscarEnderecoNoMapa,
                      icon: buscandoEndereco
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.search_rounded),
                      label: Text(
                        buscandoEndereco
                            ? 'Buscando endereço...'
                            : 'Validar endereço no Google Maps',
                      ),
                    ),
                    if (_localizacaoConfirmada &&
                        _latitude != null &&
                        _longitude != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.secondaryColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.secondaryColor.withValues(
                              alpha: 0.3,
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline,
                              color: AppTheme.secondaryColor,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Localização confirmada (${_latitude!.toStringAsFixed(4)}, ${_longitude!.toStringAsFixed(4)})',
                                style: const TextStyle(
                                  color: AppTheme.secondaryColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    ElevatedButton.icon(
                      onPressed: ocupado ? null : _salvar,
                      icon: salvando
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_outlined),
                      label: Text(
                        widget.isEdicao ? 'Atualizar evento' : 'Salvar evento',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
