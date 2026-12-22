import 'package:flutter/material.dart';

import 'core/di/app_dependencies.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/auth/screens/splash_screen.dart';

/// Widget raíz de la aplicación móvil Panelain.
class PanelainApp extends StatefulWidget {
  const PanelainApp({super.key, this.dependencies});

  final AppDependencies? dependencies;

  @override
  State<PanelainApp> createState() => _PanelainAppState();
}

class _PanelainAppState extends State<PanelainApp> {
  late final AppDependencies _dependencies;
  late final bool _ownsDependencies;

  @override
  void initState() {
    super.initState();
    _ownsDependencies = widget.dependencies == null;
    _dependencies = widget.dependencies ?? AppDependencies();
    _dependencies.sessionController.setOnSessionExpired(_handleSessionExpired);
  }

  @override
  void dispose() {
    _dependencies.sessionController.setOnSessionExpired(null);
    if (_ownsDependencies) {
      _dependencies.dispose();
    }
    super.dispose();
  }

  void _handleSessionExpired() {
    _dependencies.navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
    _dependencies.scaffoldMessengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Tu sesión expiró o fue cerrada. Inicia sesión nuevamente.',
          ),
          backgroundColor: Color(0xFFB3392B),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      dependencies: _dependencies,
      child: MaterialApp(
        title: 'Panelain',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        navigatorKey: _dependencies.navigatorKey,
        scaffoldMessengerKey: _dependencies.scaffoldMessengerKey,
        home: const SplashScreen(),
      ),
    );
  }
}
