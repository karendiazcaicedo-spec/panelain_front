import '../../../core/utils/parsers.dart';
import '../../panelas/models/tipo_panela.dart';
import 'tipo_movimiento.dart';

/// Modelo `MovimientoResponse` del backend Panelain.
class MovimientoInventario {
  const MovimientoInventario({
    required this.id,
    required this.panelaId,
    required this.panelaNombre,
    required this.panelaTipo,
    required this.panelaPresentacion,
    required this.usuarioId,
    required this.usuarioNombre,
    this.produccionId,
    required this.tipo,
    required this.cantidad,
    required this.stockAnterior,
    required this.stockNuevo,
    required this.motivo,
    required this.fecha,
  });

  final int id;
  final int panelaId;
  final String panelaNombre;
  final TipoPanela panelaTipo;
  final String panelaPresentacion;
  final int usuarioId;
  final String usuarioNombre;
  final int? produccionId;
  final TipoMovimiento tipo;
  final double cantidad;
  final double stockAnterior;
  final double stockNuevo;
  final String motivo;
  final DateTime fecha;

  factory MovimientoInventario.fromJson(Map<String, dynamic> json) {
    return MovimientoInventario(
      id: (json['id'] as num).toInt(),
      panelaId: (json['panela_id'] as num).toInt(),
      panelaNombre: json['panela_nombre']?.toString() ?? '',
      panelaTipo: TipoPanela.fromApi(json['panela_tipo']?.toString() ?? 'OTRA'),
      panelaPresentacion: json['panela_presentacion']?.toString() ?? '',
      usuarioId: (json['usuario_id'] as num).toInt(),
      usuarioNombre: json['usuario_nombre']?.toString() ?? '',
      produccionId: (json['produccion_id'] as num?)?.toInt(),
      tipo: TipoMovimiento.fromApi(json['tipo']?.toString() ?? 'AJUSTE_ENTRADA'),
      cantidad: parseDecimal(json['cantidad']),
      stockAnterior: parseDecimal(json['stock_anterior']),
      stockNuevo: parseDecimal(json['stock_nuevo']),
      motivo: json['motivo']?.toString() ?? '',
      fecha: parseApiDateTime(json['fecha'] as String),
    );
  }
}

/// Payload para `POST /api/v1/inventario/ajustes`.
class AjusteInventarioRequest {
  const AjusteInventarioRequest({
    required this.panelaId,
    required this.tipo,
    required this.cantidad,
    required this.motivo,
  });

  final int panelaId;
  final TipoAjuste tipo;
  final double cantidad;
  final String motivo;

  Map<String, dynamic> toJson() {
    return {
      'panela_id': panelaId,
      'tipo': tipo.apiValue,
      'cantidad': formatDecimalForApi(cantidad),
      'motivo': motivo.trim(),
    };
  }
}
