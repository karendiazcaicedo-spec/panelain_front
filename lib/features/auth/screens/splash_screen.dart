import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/widgets/state_views.dart';
import '../../home/screens/home_screen.dart';
import '../services/session_controller.dart';
import 'login_screen.dart';

/// Pantalla inicial que verifica el token guardado mediante `GET /auth/me`.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  String? _networkError;
  bool _isChecking = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkSession();
    });
  }

  Future<void> _checkSession() async {
    setState(() {
      _isChecking = true;
      _networkError = null;
    });

    final result =
        await AppScope.of(context).sessionController.restoreSession();
    if (!mounted) return;

    switch (result.status) {
      case SessionRestoreStatus.authenticated:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      case SessionRestoreStatus.unauthenticated:
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const LoginScreen()),
        );
      case SessionRestoreStatus.networkError:
        setState(() {
          _isChecking = false;
          _networkError = result.message;
        });
    }
  }

  Future<void> _goToLogin() async {
    await AppScope.of(context).sessionController.clearLocalSession();
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: _isChecking
            ? Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Image.asset(
                        'assets/icon/panelain_icon.png',
                        width: 84,
                        height: 84,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Container(
                          width: 84,
                          height: 84,
                          color: colorScheme.primary,
                          child: const Icon(
                            Icons.factory_rounded,
                            color: Colors.white,
                            size: 44,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Panelain',
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Verificando sesión...',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                    ),
                    const SizedBox(height: 24),
                    const CircularProgressIndicator(),
                  ],
                ),
              )
            : ErrorStateView(
                message: _networkError ??
                    'No fue posible validar tu sesión en este momento.',
                onRetry: _checkSession,
                secondaryAction: TextButton(
                  onPressed: _goToLogin,
                  child: const Text('Ir al inicio de sesión'),
                ),
              ),
      ),
    );
  }
}
