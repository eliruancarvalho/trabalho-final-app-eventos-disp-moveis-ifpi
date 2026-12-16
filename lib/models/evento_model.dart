import 'package:cloud_firestore/cloud_firestore.dart';

/// Modelo de dados que representa um evento salvo no Cloud Firestore.
///
/// Contém informações descritivas, data/hora, endereço e coordenadas
/// geográficas usadas para exibir marcadores e traçar rotas no Google Maps.
class EventoModel {
  final String id;
  final String titulo;
  final String descricao;
  final DateTime dataHora;
  final String endereco;
  final double latitude;
  final double longitude;
  final String criadorId;
  final String criadorNome;
  final DateTime criadoEm;

  const EventoModel({
    required this.id,
    required this.titulo,
    required this.descricao,
    required this.dataHora,
    required this.endereco,
    required this.latitude,
    required this.longitude,
    required this.criadorId,
    required this.criadorNome,
    required this.criadoEm,
  });

  /// Converte o evento para o formato [Map] aceito pelo Cloud Firestore.
  ///
  /// As datas são salvas como [Timestamp] para permitir ordenação nativa
  /// e filtros eficientes diretamente no banco de dados.
  Map<String, dynamic> toMap() {
    return {
      'titulo': titulo,
      'descricao': descricao,
      'dataHora': Timestamp.fromDate(dataHora),
      'endereco': endereco,
      'latitude': latitude,
      'longitude': longitude,
      'criadorId': criadorId,
      'criadorNome': criadorNome,
      'criadoEm': Timestamp.fromDate(criadoEm),
    };
  }

  /// Reconstrói um [EventoModel] a partir de um mapa do Firestore ou JSON.
  factory EventoModel.fromMap(Map<String, dynamic> map, {required String id}) {
    return EventoModel(
      id: id,
      titulo: map['titulo'] as String? ?? '',
      descricao: map['descricao'] as String? ?? '',
      dataHora: _parseDateTime(map['dataHora']),
      endereco: map['endereco'] as String? ?? '',
      latitude: (map['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (map['longitude'] as num?)?.toDouble() ?? 0.0,
      criadorId: map['criadorId'] as String? ?? '',
      criadorNome: map['criadorNome'] as String? ?? 'Organizador',
      criadoEm: _parseDateTime(map['criadoEm']),
    );
  }

  /// Converte diferentes representações de data ([Timestamp], [DateTime] ou
  /// [String] ISO-8601) de forma segura, facilitando também testes unitários.
  static DateTime _parseDateTime(dynamic value) {
    if (value is Timestamp) {
      return value.toDate();
    }
    if (value is DateTime) {
      return value;
    }
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }
    return DateTime.now();
  }

  /// Retorna uma cópia do evento com os campos atualizados.
  EventoModel copyWith({
    String? id,
    String? titulo,
    String? descricao,
    DateTime? dataHora,
    String? endereco,
    double? latitude,
    double? longitude,
    String? criadorId,
    String? criadorNome,
    DateTime? criadoEm,
  }) {
    return EventoModel(
      id: id ?? this.id,
      titulo: titulo ?? this.titulo,
      descricao: descricao ?? this.descricao,
      dataHora: dataHora ?? this.dataHora,
      endereco: endereco ?? this.endereco,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      criadorId: criadorId ?? this.criadorId,
      criadorNome: criadorNome ?? this.criadorNome,
      criadoEm: criadoEm ?? this.criadoEm,
    );
  }
}
