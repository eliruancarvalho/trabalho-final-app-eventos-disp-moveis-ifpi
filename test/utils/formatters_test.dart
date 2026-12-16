import 'package:eventos_app/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Formatters', () {
    final dataExemplo = DateTime(2026, 12, 7, 19, 30);

    test('formatarData retorna padrão brasileiro dd/MM/yyyy', () {
      expect(Formatters.formatarData(dataExemplo), equals('07/12/2026'));
    });

    test('formatarHora retorna padrão 24h HH:mm', () {
      expect(Formatters.formatarHora(dataExemplo), equals('19:30'));
    });

    test('formatarDataHora combina data e hora de forma legível', () {
      expect(
        Formatters.formatarDataHora(dataExemplo),
        equals('07/12/2026 às 19:30'),
      );
    });
  });
}
