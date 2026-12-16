import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';

/// Controlador responsável pelas regras de negócio e estado de autenticação.
///
/// Usa [ChangeNotifier] (Provider) para notificar as telas sempre que
/// o usuário faz login, cadastro, logout ou quando ocorre algum erro.
class AuthController extends ChangeNotifier {
  final AuthService _authService;
  final FirestoreService _firestoreService;
  StreamSubscription<User?>? _authSubscription;

  UserModel? _usuarioLogado;
  bool _inicializando = true;
  bool _carregando = false;
  String? _mensagemErro;

  AuthController({
    AuthService? authService,
    FirestoreService? firestoreService,
    bool escutarAutenticacao = true,
  }) : _authService = authService ?? AuthService(),
       _firestoreService = firestoreService ?? FirestoreService() {
    if (escutarAutenticacao) {
      _iniciarEscutaAutenticacao();
    } else {
      _inicializando = false;
    }
  }

  /// Dados do usuário autenticado no momento (ou `null` se desconectado).
  UserModel? get usuarioLogado => _usuarioLogado;

  /// Indica se existe um usuário logado.
  bool get estaAutenticado => _usuarioLogado != null;

  /// Indica se o app ainda está verificando a sessão inicial do Firebase.
  bool get inicializando => _inicializando;

  /// Indica se uma operação de login/cadastro/recuperação está em andamento.
  bool get carregando => _carregando;

  /// Última mensagem de erro amigável para exibição na interface.
  String? get mensagemErro => _mensagemErro;

  /// Escuta continuamente mudanças de sessão do Firebase Authentication.
  void _iniciarEscutaAutenticacao() {
    _authSubscription = _authService.authStateChanges.listen(
      (user) async {
        if (user == null) {
          _usuarioLogado = null;
          _inicializando = false;
          notifyListeners();
          return;
        }

        try {
          final perfil = await _firestoreService.buscarUsuario(user.uid);
          _usuarioLogado =
              perfil ??
              UserModel(
                uid: user.uid,
                nome:
                    (user.displayName != null &&
                        user.displayName!.trim().isNotEmpty)
                    ? user.displayName!.trim()
                    : (user.email?.split('@').first ?? 'Usuário'),
                email: user.email ?? '',
                fotoUrl: user.photoURL,
              );
        } catch (_) {
          // Caso o Firestore esteja temporariamente indisponível, usa dados do Auth.
          _usuarioLogado = UserModel(
            uid: user.uid,
            nome: user.displayName ?? 'Usuário',
            email: user.email ?? '',
            fotoUrl: user.photoURL,
          );
        }

        _inicializando = false;
        notifyListeners();
      },
      onError: (_) {
        _inicializando = false;
        notifyListeners();
      },
    );
  }

  /// Efetua login com e-mail e senha. Retorna `true` em caso de sucesso.
  Future<bool> entrarComEmailESenha({
    required String email,
    required String senha,
  }) async {
    return _executarOperacao(() async {
      _usuarioLogado = await _authService.entrarComEmailESenha(
        email: email,
        senha: senha,
      );
      return true;
    });
  }

  /// Cadastra uma nova conta e autentica o usuário. Retorna `true` se concluir.
  Future<bool> cadastrar({
    required String nome,
    required String email,
    required String senha,
  }) async {
    return _executarOperacao(() async {
      _usuarioLogado = await _authService.cadastrarComEmailESenha(
        nome: nome,
        email: email,
        senha: senha,
      );
      return true;
    });
  }

  /// Solicita o envio do e-mail de recuperação de senha.
  Future<bool> recuperarSenha(String email) async {
    return _executarOperacao(() async {
      await _authService.recuperarSenha(email);
      return true;
    });
  }

  /// Efetua login com conta Google. Retorna `false` se falhar ou for cancelado.
  Future<bool> entrarComGoogle() async {
    return _executarOperacao(() async {
      final usuario = await _authService.entrarComGoogle();
      if (usuario == null) {
        return false;
      }
      _usuarioLogado = usuario;
      return true;
    });
  }

  /// Encerra a sessão do usuário atual.
  Future<void> sair() async {
    _carregando = true;
    _mensagemErro = null;
    notifyListeners();

    try {
      await _authService.sair();
      _usuarioLogado = null;
    } catch (e) {
      _mensagemErro = _extrairMensagemErro(e);
    } finally {
      _carregando = false;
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

  /// Centraliza controle de loading e captura de exceções das operações de Auth.
  Future<bool> _executarOperacao(Future<bool> Function() acao) async {
    _carregando = true;
    _mensagemErro = null;
    notifyListeners();

    try {
      return await acao();
    } catch (e) {
      _mensagemErro = _extrairMensagemErro(e);
      return false;
    } finally {
      _carregando = false;
      notifyListeners();
    }
  }

  String _extrairMensagemErro(Object erro) {
    return erro.toString().replaceFirst('Exception: ', '');
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}
