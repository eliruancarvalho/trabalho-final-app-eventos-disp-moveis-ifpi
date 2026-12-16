import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../controllers/auth_controller.dart';
import '../controllers/evento_controller.dart';
import '../controllers/map_controller.dart';
import 'home_view.dart';
import 'login_view.dart';

/// Porta de entrada do aplicativo que decide qual tela exibir conforme
/// o estado de autenticação do usuário.
///
/// - Enquanto verifica a sessão inicial: exibe carregamento.
/// - Se autenticado: inicia a escuta dos eventos e abre [HomeView].
/// - Se desconectado: encerra a escuta de dados privados e abre [LoginView].
class AuthWrapper extends StatefulWidget {
  const AuthWrapper({super.key});

  @override
  State<AuthWrapper> createState() => _AuthWrapperState();
}

class _AuthWrapperState extends State<AuthWrapper> {
  bool _estavaAutenticado = false;

  @override
  Widget build(BuildContext context) {
    final authController = context.watch<AuthController>();

    if (authController.inicializando) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.event_available_rounded, size: 56),
              SizedBox(height: 16),
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Carregando...'),
            ],
          ),
        ),
      );
    }

    final autenticado = authController.estaAutenticado;
    if (autenticado != _estavaAutenticado) {
      _estavaAutenticado = autenticado;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final eventoController = context.read<EventoController>();
        final mapController = context.read<MapController>();
        if (autenticado) {
          eventoController.iniciarEscutaEventos();
        } else {
          eventoController.pararEscutaEventos();
          mapController.limparEstado();
        }
      });
    }

    return autenticado ? const HomeView() : const LoginView();
  }
}
