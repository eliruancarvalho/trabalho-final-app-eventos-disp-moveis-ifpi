import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/evento_model.dart';
import '../models/user_model.dart';
import '../utils/app_constants.dart';

/// Serviço responsável por todas as operações no banco de dados Cloud Firestore.
///
/// Gerencia duas coleções principais:
/// - `usuarios`: perfis dos usuários autenticados.
/// - `eventos`: eventos cadastrados com data, descrição e coordenadas no mapa.
class FirestoreService {
  final FirebaseFirestore _firestore;

  FirestoreService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _usuariosRef =>
      _firestore.collection(AppConstants.usuariosCollection);

  CollectionReference<Map<String, dynamic>> get _eventosRef =>
      _firestore.collection(AppConstants.eventosCollection);

  /// Salva ou atualiza o perfil de um usuário usando seu `uid` como chave.
  Future<void> salvarUsuario(UserModel usuario) async {
    await _usuariosRef
        .doc(usuario.uid)
        .set(usuario.toMap(), SetOptions(merge: true));
  }

  /// Busca os dados de perfil de um usuário pelo `uid`.
  Future<UserModel?> buscarUsuario(String uid) async {
    final doc = await _usuariosRef.doc(uid).get();
    final data = doc.data();
    if (!doc.exists || data == null) return null;
    return UserModel.fromMap(data, uid: doc.id);
  }

  /// Retorna um [Stream] em tempo real com todos os eventos ordenados por data.
  Stream<List<EventoModel>> listarEventos() {
    return _eventosRef
        .orderBy('dataHora', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => EventoModel.fromMap(doc.data(), id: doc.id))
              .toList(),
        );
  }

  /// Cria um novo evento no Firestore e retorna o ID gerado automaticamente.
  Future<String> criarEvento(EventoModel evento) async {
    final docRef = await _eventosRef.add(evento.toMap());
    return docRef.id;
  }

  /// Atualiza os dados de um evento existente no Firestore.
  Future<void> atualizarEvento(EventoModel evento) async {
    await _eventosRef.doc(evento.id).update(evento.toMap());
  }

  /// Exclui um evento do Firestore a partir do seu [eventoId].
  Future<void> excluirEvento(String eventoId) async {
    await _eventosRef.doc(eventoId).delete();
  }
}
