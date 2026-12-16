/// Funções utilitárias de validação de formulários.
///
/// Centralizar validações aqui garante consistência entre as telas de
/// autenticação e cadastro de eventos, além de proteger a integridade dos dados.
class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[\w\.\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$',
  );

  /// Valida se o e-mail foi preenchido e possui formato válido.
  static String? validarEmail(String? value) {
    final texto = value?.trim() ?? '';
    if (texto.isEmpty) {
      return 'Informe seu e-mail.';
    }
    if (!_emailRegex.hasMatch(texto)) {
      return 'Digite um e-mail válido.';
    }
    return null;
  }

  /// Valida se a senha atende ao requisito mínimo de 6 caracteres (padrão Firebase).
  static String? validarSenha(String? value) {
    final texto = value ?? '';
    if (texto.isEmpty) {
      return 'Informe sua senha.';
    }
    if (texto.length < 6) {
      return 'A senha deve ter pelo menos 6 caracteres.';
    }
    return null;
  }

  /// Valida se a confirmação de senha coincide com a senha digitada.
  static String? validarConfirmacaoSenha(String? value, String senhaOriginal) {
    final texto = value ?? '';
    if (texto.isEmpty) {
      return 'Confirme sua senha.';
    }
    if (texto != senhaOriginal) {
      return 'As senhas não coincidem.';
    }
    return null;
  }

  /// Valida o nome completo ou nome de exibição do usuário.
  static String? validarNome(String? value) {
    final texto = value?.trim() ?? '';
    if (texto.isEmpty) {
      return 'Informe seu nome.';
    }
    if (texto.length < 2) {
      return 'O nome deve ter pelo menos 2 caracteres.';
    }
    return null;
  }

  /// Valida qualquer campo de texto obrigatório (ex.: título, descrição, endereço).
  static String? validarCampoObrigatorio(String? value, String nomeCampo) {
    final texto = value?.trim() ?? '';
    if (texto.isEmpty) {
      return 'Informe $nomeCampo.';
    }
    return null;
  }
}
