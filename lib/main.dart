import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'controllers/auth_controller.dart';
import 'controllers/evento_controller.dart';
import 'controllers/map_controller.dart';
import 'utils/app_theme.dart';
import 'views/auth_wrapper.dart';

/// Ponto de entrada do aplicativo PorAi.
///
/// Inicializa o binding do Flutter e o Firebase antes de renderizar a árvore
/// de widgets com os controladores registrados via [MultiProvider].
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  runApp(const EventosApp());
}

class EventosApp extends StatelessWidget {
  /// Permite injetar tela e controladores customizados em testes automatizados.
  final Widget? home;
  final AuthController? authController;
  final EventoController? eventoController;
  final MapController? mapController;

  const EventosApp({
    super.key,
    this.home,
    this.authController,
    this.eventoController,
    this.mapController,
  });

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        if (authController != null)
          ChangeNotifierProvider<AuthController>.value(value: authController!)
        else
          ChangeNotifierProvider(create: (_) => AuthController()),
        if (eventoController != null)
          ChangeNotifierProvider<EventoController>.value(
            value: eventoController!,
          )
        else
          ChangeNotifierProvider(create: (_) => EventoController()),
        if (mapController != null)
          ChangeNotifierProvider<MapController>.value(value: mapController!)
        else
          ChangeNotifierProvider(create: (_) => MapController()),
      ],
      child: MaterialApp(
        title: 'PorAi',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: home ?? const AuthWrapper(),
      ),
    );
  }
}
