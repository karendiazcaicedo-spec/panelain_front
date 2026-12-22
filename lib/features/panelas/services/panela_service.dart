import '../../../core/network/api_client.dart';
import '../models/panela.dart';
import '../models/tipo_panela.dart';

/// Servicio para gestionar el catálogo de panelas (`/panelas`).
class PanelaService {
  PanelaService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<Panela>> listar({
    TipoPanela? tipo,
    String? buscar,
    bool incluirInactivas = false,
  }) async {
    final query = <String, String>{};
    if (tipo != null) {
      query['tipo'] = tipo.apiValue;
    }
    final searchText = buscar?.trim();
    if (searchText != null && searchText.isNotEmpty) {
      query['buscar'] = searchText;
    }
    if (incluirInactivas) {
      query['incluir_inactivas'] = 'true';
    }

    final data = await _apiClient.get(
      '/panelas',
      queryParameters: query.isEmpty ? null : query,
    );
    final list = data as List<dynamic>;
    return list
        .map((item) => Panela.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Panela> obtenerPorId(int id) async {
    final data = await _apiClient.get('/panelas/$id');
    return Panela.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Panela> crear(CreatePanelaRequest request) async {
    final data = await _apiClient.post(
      '/panelas',
      body: request.toJson(),
    );
    return Panela.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Panela> actualizar(int id, UpdatePanelaRequest request) async {
    final data = await _apiClient.put(
      '/panelas/$id',
      body: request.toJson(),
    );
    return Panela.fromJson(Map<String, dynamic>.from(data as Map));
  }

  /// Borrado lógico: marca la panela con `activo = false`.
  Future<Panela> desactivar(int id) async {
    final data = await _apiClient.delete('/panelas/$id');
    return Panela.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
