/// Configuración centralizada de la API REST Panelain.
///
/// Por defecto apunta al backend desplegado en Render (HTTPS).
/// Puede sobrescribirse en tiempo de compilación o ejecución mediante:
/// `--dart-define=API_BASE_URL=http://10.0.2.2:8000/api/v1`
class ApiConfig {
  ApiConfig._();

  static const String defaultProductionBaseUrl =
      'https://panelain-dev.onrender.com/api/v1';

  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  /// Tiempo máximo de espera por petición HTTP (60s para tolerar cold starts
  /// del plan gratuito de Render).
  static const Duration requestTimeout = Duration(seconds: 60);

  /// URL base de la API incluyendo el prefijo `/api/v1` (sin barra final).
  static String get baseUrl {
    final trimmed = _envBaseUrl.trim();
    if (trimmed.isNotEmpty) {
      return _removeTrailingSlash(trimmed);
    }

    return defaultProductionBaseUrl;
  }

  /// URL del endpoint de healthcheck (`/health`), ubicada fuera de `/api/v1`.
  static String get healthUrl {
    final uri = Uri.parse(baseUrl);
    return uri.resolve('/health').toString();
  }

  static String _removeTrailingSlash(String url) {
    var result = url;
    while (result.endsWith('/')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }
}
