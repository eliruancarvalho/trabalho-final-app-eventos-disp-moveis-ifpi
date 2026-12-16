/// Modelo de dados que representa um usuário autenticado no aplicativo.
///
/// Utilizado para armazenar informações básicas do perfil no Cloud Firestore
/// e exibir dados do usuário logado nas telas.
class UserModel {
  final String uid;
  final String nome;
  final String email;
  final String? fotoUrl;

  const UserModel({
    required this.uid,
    required this.nome,
    required this.email,
    this.fotoUrl,
  });

  /// Converte o objeto [UserModel] em um mapa compatível com o Firestore.
  Map<String, dynamic> toMap() {
    return {'uid': uid, 'nome': nome, 'email': email, 'fotoUrl': fotoUrl};
  }

  /// Cria uma instância de [UserModel] a partir de um mapa vindo do Firestore.
  factory UserModel.fromMap(Map<String, dynamic> map, {String? uid}) {
    return UserModel(
      uid: uid ?? (map['uid'] as String? ?? ''),
      nome: map['nome'] as String? ?? 'Usuário',
      email: map['email'] as String? ?? '',
      fotoUrl: map['fotoUrl'] as String?,
    );
  }

  /// Retorna uma cópia do usuário alterando apenas os campos informados.
  UserModel copyWith({
    String? uid,
    String? nome,
    String? email,
    String? fotoUrl,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      nome: nome ?? this.nome,
      email: email ?? this.email,
      fotoUrl: fotoUrl ?? this.fotoUrl,
    );
  }
}
