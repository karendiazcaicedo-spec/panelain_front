import '../../../core/utils/parsers.dart';
import '../../panelas/models/tipo_panela.dart';

/// Modelo `ProduccionResponse` del backend Panelain.
class Produccion {
  const Produccion({
    required this.id,
    required this.panelaId,
    required this.panelaNombre,
    required this.panelaTipo,
    required this.panelaPresentacion,
    required this.usuarioId,
    required this.usuarioNombre,
    required this.lote,
    required this.fecha,
    required this.cantidad,
    this.observaciones,
    required this.creadoEn,
  });

  final int id;
  final int panelaId;
  final String panelaNombre;
  final TipoPanela panelaTipo;
  final String panelaPresentacion;
  final int usuarioId;
  final String usuarioNombre;
  final String lote;
  final DateTime fecha;
  final double cantidad;
  final String? observaciones;
  final DateTime creadoEn;

  factory Produccion.fromJson(Map<String, dynamic> json) {
    return Produccion(
      id: (json['id'] as num).toInt(),
      panelaId: (json['panela_id'] as num).toInt(),
      panelaNombre: json['panela_nombre']?.toString() ?? '',
      panelaTipo: TipoPanela.fromApi(json['panela_tipo']?.toString() ?? 'OTRA'),
      panelaPresentacion: json['panela_presentacion']?.toString() ?? '',
      usuarioId: (json['usuario_id'] as num).toInt(),
      usuarioNombre: json['usuario_nombre']?.toString() ?? '',
      lote: json['lote']?.toString() ?? '',
      fecha: parseApiDate(json['fecha'] as String),
      cantidad: parseDecimal(json['cantidad']),
      observaciones: json['observaciones']?.toString(),
      creadoEn: parseApiDateTime(json['creado_en'] as String),
    );
  }
}

/// Payload para `POST /api/v1/produccion`.
class RegistrarProduccionRequest {
  const RegistrarProduccionRequest({
    required this.panelaId,
    required this.lote,
    required this.fecha,
    required this.cantidad,
    this.observaciones,
  });

  final int panelaId;
  final String lote;
  final DateTime fecha;
  final double cantidad;
  final String? observaciones;

  Map<String, dynamic> toJson() {
    final trimmedObs = observaciones?.trim();
    return {
      'panela_id': panelaId,
      'lote': lote.trim(),
      'fecha': toApiDate(fecha),
      'cantidad': formatDecimalForApi(cantidad),
      if (trimmedObs != null && trimmedObs.isNotEmpty)
        'observaciones': trimmedObs,
    };
  }
}
