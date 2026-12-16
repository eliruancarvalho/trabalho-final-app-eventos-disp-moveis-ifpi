import 'package:intl/intl.dart';

/// Funções auxiliares para formatação amigável de datas e horários.
class Formatters {
  Formatters._();

  static final DateFormat _dataFormat = DateFormat('dd/MM/yyyy');
  static final DateFormat _horaFormat = DateFormat('HH:mm');

  /// Retorna a data no padrão brasileiro (ex.: `07/12/2026`).
  static String formatarData(DateTime data) {
    return _dataFormat.format(data);
  }

  /// Retorna o horário no padrão 24h (ex.: `19:30`).
  static String formatarHora(DateTime data) {
    return _horaFormat.format(data);
  }

  /// Retorna data e hora combinados (ex.: `07/12/2026 às 19:30`).
  static String formatarDataHora(DateTime data) {
    return '${formatarData(data)} às ${formatarHora(data)}';
  }
}
