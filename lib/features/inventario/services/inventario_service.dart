import '../../../core/network/api_client.dart';
import '../../panelas/models/tipo_panela.dart';
import '../models/inventario_item.dart';
import '../models/movimiento_inventario.dart';
import '../models/tipo_movimiento.dart';

/// Servicio de stock actual, movimientos y ajustes manuales (`/inventario`).
class InventarioService {
  InventarioService(this._apiClient);

  final ApiClient _apiClient;

  Future<List<InventarioItem>> obtenerStock({
    TipoPanela? tipo,
    bool soloConStock = false,
  }) async {
    final query = <String, String>{};
    if (tipo != null) {
      query['tipo'] = tipo.apiValue;
    }
    if (soloConStock) {
      query['solo_con_stock'] = 'true';
    }

    final data = await _apiClient.get(
      '/inventario',
      queryParameters: query.isEmpty ? null : query,
    );
    final list = data as List<dynamic>;
    return list
        .map((item) =>
            InventarioItem.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<List<MovimientoInventario>> obtenerMovimientos({
    int? panelaId,
    TipoMovimiento? tipo,
    int limite = 100,
  }) async {
    final query = <String, String>{
      'limite': limite.clamp(1, 500).toString(),
    };
    if (panelaId != null) {
      query['panela_id'] = panelaId.toString();
    }
    if (tipo != null) {
      query['tipo'] = tipo.apiValue;
    }

    final data = await _apiClient.get(
      '/inventario/movimientos',
      queryParameters: query,
    );
    final list = data as List<dynamic>;
    return list
        .map((item) => MovimientoInventario.fromJson(
            Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<MovimientoInventario> registrarAjuste(
    AjusteInventarioRequest request,
  ) async {
    final data = await _apiClient.post(
      '/inventario/ajustes',
      body: request.toJson(),
    );
    return MovimientoInventario.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }
}
