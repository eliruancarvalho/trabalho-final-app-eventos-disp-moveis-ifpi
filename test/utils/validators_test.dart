import 'package:eventos_app/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Validators', () {
    test('validarEmail rejeita vazio e formato inválido', () {
      expect(Validators.validarEmail(''), isNotNull);
      expect(Validators.validarEmail('   '), isNotNull);
      expect(Validators.validarEmail('usuario_sem_arroba'), isNotNull);
      expect(Validators.validarEmail('usuario@dominio'), isNotNull);
    });

    test('validarEmail aceita e-mails válidos', () {
      expect(Validators.validarEmail('aluno@ifpi.edu.br'), isNull);
      expect(Validators.validarEmail('teste.usuario@gmail.com'), isNull);
    });

    test('validarSenha exige mínimo de 6 caracteres', () {
      expect(Validators.validarSenha(''), isNotNull);
      expect(Validators.validarSenha('12345'), isNotNull);
      expect(Validators.validarSenha('123456'), isNull);
    });

    test('validarConfirmacaoSenha verifica igualdade com a senha original', () {
      expect(Validators.validarConfirmacaoSenha('', '123456'), isNotNull);
      expect(Validators.validarConfirmacaoSenha('654321', '123456'), isNotNull);
      expect(Validators.validarConfirmacaoSenha('123456', '123456'), isNull);
    });

    test('validarNome exige pelo menos 2 caracteres', () {
      expect(Validators.validarNome(''), isNotNull);
      expect(Validators.validarNome('A'), isNotNull);
      expect(Validators.validarNome('Eli'), isNull);
    });

    test('validarCampoObrigatorio valida preenchimento', () {
      expect(Validators.validarCampoObrigatorio('  ', 'o título'), isNotNull);
      expect(
        Validators.validarCampoObrigatorio('Semana de Tecnologia', 'o título'),
        isNull,
      );
    });
  });
}
