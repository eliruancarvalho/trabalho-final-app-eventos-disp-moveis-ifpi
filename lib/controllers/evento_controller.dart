import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/evento_model.dart';
import '../models/user_model.dart';
import '../services/firestore_service.dart';

/// Controlador responsável pela lógica de negócio dos eventos.
///
/// Mantém a lista sincronizada em tempo real com o Firestore, gerencia filtros
/// de busca e controla permissões de edição/exclusão por autor.
class EventoController extends ChangeNotifier {
  final FirestoreService _firestoreService;
  StreamSubscription<List<EventoModel>>? _eventosSubscription;

  List<EventoModel> _eventos = [];
  bool _carregando = false;
  bool _salvando = false;
  String? _mensagemErro;
  String _termoBusca = '';

  EventoController({FirestoreService? firestoreService})
    : _firestoreService = firestoreService ?? FirestoreService();

  /// Lista completa de eventos carregados do Firestore.
  List<EventoModel> get eventos => List.unmodifiable(_eventos);

  /// Lista de eventos filtrada pelo [termoBusca] (título, descrição ou endereço).
  List<EventoModel> get eventosFiltrados {
    final filtro = _termoBusca.trim().toLowerCase();
    if (filtro.isEmpty) {
      return eventos;
    }

    return _eventos.where((evento) {
      return evento.titulo.toLowerCase().contains(filtro) ||
          evento.descricao.toLowerCase().contains(filtro) ||
          evento.endereco.toLowerCase().contains(filtro);
    }).toList();
  }

  bool get carregando => _carregando;
  bool get salvando => _salvando;
  String? get mensagemErro => _mensagemErro;
  String get termoBusca => _termoBusca;

  /// Inicia a escuta em tempo real dos eventos no Firestore.
  void iniciarEscutaEventos() {
    if (_eventosSubscription != null) return;

    _carregando = true;
    _mensagemErro = null;
    notifyListeners();

    _eventosSubscription = _firestoreService.listarEventos().listen(
      (lista) {
        _eventos = lista;
        _carregando = false;
        _mensagemErro = null;
        notifyListeners();
      },
      onError: (Object erro) {
        _carregando = false;
        _mensagemErro =
            'Erro ao carregar eventos: ${_extrairMensagemErro(erro)}';
        notifyListeners();
      },
    );
  }

  /// Interrompe a escuta em tempo real e limpa a lista local (ex.: ao fazer logout).
  void pararEscutaEventos() {
    _eventosSubscription?.cancel();
    _eventosSubscription = null;
    _eventos = [];
    _termoBusca = '';
    _carregando = false;
    _mensagemErro = null;
    notifyListeners();
  }

  /// Atualiza o termo usado para filtrar os eventos exibidos na lista.
  void atualizarBusca(String termo) {
    _termoBusca = termo;
    notifyListeners();
  }

  /// Regra de negócio de segurança: apenas o criador pode editar ou excluir o evento.
  bool podeGerenciarEvento(EventoModel evento, String? uidUsuario) {
    return uidUsuario != null && evento.criadorId == uidUsuario;
  }

  /// Cria e salva um novo evento no Cloud Firestore.
  Future<bool> criarEvento({
    required String titulo,
    required String descricao,
    required DateTime dataHora,
    required String endereco,
    required double latitude,
    required double longitude,
    required UserModel criador,
  }) async {
    _salvando = true;
    _mensagemErro = null;
    notifyListeners();

    try {
      final novoEvento = EventoModel(
        id: '',
        titulo: titulo.trim(),
        descricao: descricao.trim(),
        dataHora: dataHora,
        endereco: endereco.trim(),
        latitude: latitude,
        longitude: longitude,
        criadorId: criador.uid,
        criadorNome: criador.nome,
        criadoEm: DateTime.now(),
      );

      await _firestoreService.criarEvento(novoEvento);
      return true;
    } catch (e) {
      _mensagemErro =
          'Não foi possível salvar o evento: ${_extrairMensagemErro(e)}';
      return false;
    } finally {
      _salvando = false;
      notifyListeners();
    }
  }

  /// Atualiza os dados de um evento já cadastrado.
  Future<bool> atualizarEvento(EventoModel evento) async {
    _salvando = true;
    _mensagemErro = null;
    notifyListeners();

    try {
      await _firestoreService.atualizarEvento(evento);
      return true;
    } catch (e) {
      _mensagemErro =
          'Não foi possível atualizar o evento: ${_extrairMensagemErro(e)}';
      return false;
    } finally {
      _salvando = false;
      notifyListeners();
    }
  }

  /// Remove um evento do Firestore pelo seu [eventoId].
  Future<bool> excluirEvento(String eventoId) async {
    _salvando = true;
    _mensagemErro = null;
    notifyListeners();

    try {
      await _firestoreService.excluirEvento(eventoId);
      return true;
    } catch (e) {
      _mensagemErro =
          'Não foi possível excluir o evento: ${_extrairMensagemErro(e)}';
      return false;
    } finally {
      _salvando = false;
      notifyListeners();
    }
  }

  /// Limpa a mensagem de erro atual.
  void limparErro() {
    if (_mensagemErro != null) {
      _mensagemErro = null;
      notifyListeners();
    }
  }

  String _extrairMensagemErro(Object erro) {
    return erro.toString().replaceFirst('Exception: ', '');
  }

  @override
  void dispose() {
    _eventosSubscription?.cancel();
    super.dispose();
  }
}
