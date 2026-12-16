import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../models/user_model.dart';
import '../utils/app_constants.dart';
import 'firestore_service.dart';

/// Serviço responsável por toda comunicação com o Firebase Authentication
/// e o provedor Google Sign-In.
///
/// Mantém a autenticação isolada das telas e controladores, facilitando
/// manutenção, testes e tratamento amigável de erros em português.
class AuthService {
  final FirebaseAuth _auth;
  final FirestoreService _firestoreService;
  bool _googleSignInInicializado = false;

  AuthService({FirebaseAuth? auth, FirestoreService? firestoreService})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestoreService = firestoreService ?? FirestoreService();

  /// Fluxo em tempo real que informa sempre que o usuário entra ou sai do app.
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  /// Retorna o usuário atualmente autenticado no Firebase (ou `null`).
  User? get usuarioAtual => _auth.currentUser;

  /// Realiza login com e-mail e senha.
  Future<UserModel> entrarComEmailESenha({
    required String email,
    required String senha,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: senha,
      );
      final user = credential.user;
      if (user == null) {
        throw Exception('Não foi possível obter os dados do usuário.');
      }

      return await _sincronizarPerfilUsuario(user);
    } on FirebaseAuthException catch (e) {
      throw Exception(_traduzirErroFirebase(e.code));
    }
  }

  /// Cadastra uma nova conta com nome, e-mail e senha, salvando o perfil no Firestore.
  Future<UserModel> cadastrarComEmailESenha({
    required String nome,
    required String email,
    required String senha,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: senha,
      );
      final user = credential.user;
      if (user == null) {
        throw Exception('Não foi possível criar o usuário.');
      }

      await user.updateDisplayName(nome.trim());
      await user.reload();

      final userModel = UserModel(
        uid: user.uid,
        nome: nome.trim(),
        email: user.email ?? email.trim(),
        fotoUrl: user.photoURL,
      );
      await _firestoreService.salvarUsuario(userModel);
      return userModel;
    } on FirebaseAuthException catch (e) {
      throw Exception(_traduzirErroFirebase(e.code));
    }
  }

  /// Envia um e-mail de redefinição de senha pelo Firebase Authentication.
  Future<void> recuperarSenha(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw Exception(_traduzirErroFirebase(e.code));
    }
  }

  /// Realiza autenticação usando uma conta Google (`google_sign_in` v7).
  ///
  /// Retorna `null` se o usuário cancelar a seleção da conta.
  Future<UserModel?> entrarComGoogle() async {
    try {
      await _garantirGoogleSignInInicializado();

      final googleAccount = await GoogleSignIn.instance.authenticate();
      final idToken = googleAccount.authentication.idToken;

      if (idToken == null) {
        throw Exception(
          'Não foi possível obter o token do Google. Verifique o SHA-1 no Firebase.',
        );
      }

      // Tenta recuperar accessToken opcional se os escopos já estiverem autorizados.
      final authorization = await googleAccount.authorizationClient
          .authorizationForScopes(const ['email', 'profile']);

      final credential = GoogleAuthProvider.credential(
        idToken: idToken,
        accessToken: authorization?.accessToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;
      if (user == null) {
        throw Exception('Não foi possível concluir o login com Google.');
      }

      return await _sincronizarPerfilUsuario(user);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        return null;
      }
      throw Exception(
        'Erro ao entrar com Google: ${e.description ?? e.code.name}',
      );
    } on FirebaseAuthException catch (e) {
      throw Exception(_traduzirErroFirebase(e.code));
    }
  }

  /// Encerra a sessão do usuário no Firebase e no Google Sign-In.
  Future<void> sair() async {
    await _auth.signOut();
    if (_googleSignInInicializado) {
      await GoogleSignIn.instance.signOut();
    }
  }

  /// Garante que `GoogleSignIn.instance.initialize` seja chamado apenas uma vez.
  Future<void> _garantirGoogleSignInInicializado() async {
    if (_googleSignInInicializado) return;
    await GoogleSignIn.instance.initialize(
      serverClientId: AppConstants.googleServerClientId,
    );
    _googleSignInInicializado = true;
  }

  /// Garante que o perfil do usuário exista e esteja atualizado no Firestore.
  Future<UserModel> _sincronizarPerfilUsuario(User user) async {
    final existente = await _firestoreService.buscarUsuario(user.uid);
    if (existente != null) {
      return existente;
    }

    final novoUsuario = UserModel(
      uid: user.uid,
      nome: (user.displayName != null && user.displayName!.trim().isNotEmpty)
          ? user.displayName!.trim()
          : (user.email?.split('@').first ?? 'Usuário'),
      email: user.email ?? '',
      fotoUrl: user.photoURL,
    );
    await _firestoreService.salvarUsuario(novoUsuario);
    return novoUsuario;
  }

  /// Traduz os códigos de erro técnicos do Firebase Auth para mensagens claras.
  String _traduzirErroFirebase(String code) {
    switch (code) {
      case 'invalid-email':
        return 'O e-mail informado é inválido.';
      case 'user-disabled':
        return 'Esta conta foi desativada.';
      case 'user-not-found':
        return 'Nenhuma conta encontrada com este e-mail.';
      case 'wrong-password':
      case 'invalid-credential':
        return 'E-mail ou senha incorretos.';
      case 'email-already-in-use':
        return 'Este e-mail já está cadastrado.';
      case 'weak-password':
        return 'A senha é muito fraca. Use pelo menos 6 caracteres.';
      case 'too-many-requests':
        return 'Muitas tentativas seguidas. Aguarde um momento e tente novamente.';
      case 'network-request-failed':
        return 'Sem conexão com a internet. Verifique sua rede.';
      default:
        return 'Erro de autenticação ($code). Tente novamente.';
    }
  }
}
