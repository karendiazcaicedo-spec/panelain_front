import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../features/auth/services/auth_service.dart';
import '../../features/auth/services/session_controller.dart';
import '../../features/inventario/services/inventario_service.dart';
import '../../features/panelas/services/panela_service.dart';
import '../../features/produccion/services/produccion_service.dart';
import '../network/api_client.dart';
import '../network/health_service.dart';
import '../storage/token_storage.dart';

/// Contenedor liviano de dependencias compartidas e inyectables para toda la app.
class AppDependencies {
  AppDependencies({
    TokenStorage? tokenStorage,
    http.Client? httpClient,
    String? baseUrl,
    String? healthUrl,
  }) : tokenStorage = tokenStorage ?? SecureTokenStorage() {
    navigatorKey = GlobalKey<NavigatorState>();
    scaffoldMessengerKey = GlobalKey<ScaffoldMessengerState>();

    apiClient = ApiClient(
      tokenStorage: this.tokenStorage,
      httpClient: httpClient,
      baseUrl: baseUrl,
      onUnauthorized: () async {
        await sessionController.handleUnauthorized();
      },
    );

    healthService = HealthService(apiClient, healthUrl: healthUrl);
    authService = AuthService(
      apiClient: apiClient,
      tokenStorage: this.tokenStorage,
    );
    panelaService = PanelaService(apiClient);
    produccionService = ProduccionService(apiClient);
    inventarioService = InventarioService(apiClient);
    sessionController = SessionController(
      authService: authService,
      tokenStorage: this.tokenStorage,
    );
  }

  final TokenStorage tokenStorage;
  late final GlobalKey<NavigatorState> navigatorKey;
  late final GlobalKey<ScaffoldMessengerState> scaffoldMessengerKey;
  late final ApiClient apiClient;
  late final HealthService healthService;
  late final AuthService authService;
  late final PanelaService panelaService;
  late final ProduccionService produccionService;
  late final InventarioService inventarioService;
  late final SessionController sessionController;

  void dispose() {
    sessionController.dispose();
    apiClient.close();
  }
}

/// Expone [AppDependencies] en el árbol de widgets sin acoplar pantallas.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.dependencies,
    required super.child,
  });

  final AppDependencies dependencies;

  static AppDependencies of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope no encontrado en el árbol de widgets.');
    return scope!.dependencies;
  }

  @override
  bool updateShouldNotify(covariant AppScope oldWidget) =>
      dependencies != oldWidget.dependencies;
}
