import '../../../core/network/api_client.dart';
import '../../../core/utils/parsers.dart';
import '../models/produccion.dart';

/// Servicio para registrar y consultar lotes de producción (`/produccion`).
class ProduccionService {
  ProduccionService(this._apiClient);

  final ApiClient _apiClient;

  Future<Produccion> registrar(RegistrarProduccionRequest request) async {
    final data = await _apiClient.post(
      '/produccion',
      body: request.toJson(),
    );
    return Produccion.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<List<Produccion>> listar({
    DateTime? fechaDesde,
    DateTime? fechaHasta,
    String? lote,
    int? panelaId,
  }) async {
    final query = <String, String>{};
    if (fechaDesde != null) {
      query['fecha_desde'] = toApiDate(fechaDesde);
    }
    if (fechaHasta != null) {
      query['fecha_hasta'] = toApiDate(fechaHasta);
    }
    final loteText = lote?.trim();
    if (loteText != null && loteText.isNotEmpty) {
      query['lote'] = loteText;
    }
    if (panelaId != null) {
      query['panela_id'] = panelaId.toString();
    }

    final data = await _apiClient.get(
      '/produccion',
      queryParameters: query.isEmpty ? null : query,
    );
    final list = data as List<dynamic>;
    return list
        .map((item) =>
            Produccion.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Produccion> obtenerPorId(int id) async {
    final data = await _apiClient.get('/produccion/$id');
    return Produccion.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
