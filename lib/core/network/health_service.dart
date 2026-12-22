import '../config/api_config.dart';
import 'api_client.dart';

/// Estado devuelto por `GET /health`.
class HealthStatus {
  const HealthStatus({
    required this.status,
    required this.database,
    required this.app,
  });

  final String status;
  final String database;
  final String app;

  bool get isHealthy =>
      status.toLowerCase() == 'ok' && database.toLowerCase() == 'ok';

  factory HealthStatus.fromJson(Map<String, dynamic> json) {
    return HealthStatus(
      status: json['status']?.toString() ?? 'desconocido',
      database: json['database']?.toString() ?? 'desconocida',
      app: json['app']?.toString() ?? 'Panelain API',
    );
  }
}

/// Servicio para comprobar conectividad con FastAPI y PostgreSQL.
class HealthService {
  HealthService(this._apiClient, {String? healthUrl})
      : _healthUrl = healthUrl ?? ApiConfig.healthUrl;

  final ApiClient _apiClient;
  final String _healthUrl;

  Future<HealthStatus> checkHealth() async {
    final data = await _apiClient.getAbsolute(
      _healthUrl,
      authenticated: false,
    );
    return HealthStatus.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
