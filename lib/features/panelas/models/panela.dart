import '../../../core/utils/parsers.dart';
import 'tipo_panela.dart';

/// Modelo `PanelaResponse` del backend Panelain.
class Panela {
  const Panela({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.presentacion,
    required this.precioUnitario,
    required this.stockActual,
    this.descripcion,
    required this.activo,
    required this.creadoEn,
    required this.actualizadoEn,
  });

  final int id;
  final String nombre;
  final TipoPanela tipo;
  final String presentacion;
  final double precioUnitario;
  final double stockActual;
  final String? descripcion;
  final bool activo;
  final DateTime creadoEn;
  final DateTime actualizadoEn;

  factory Panela.fromJson(Map<String, dynamic> json) {
    return Panela(
      id: (json['id'] as num).toInt(),
      nombre: json['nombre']?.toString() ?? '',
      tipo: TipoPanela.fromApi(json['tipo']?.toString() ?? 'OTRA'),
      presentacion: json['presentacion']?.toString() ?? '',
      precioUnitario: parseDecimal(json['precio_unitario']),
      stockActual: parseDecimal(json['stock_actual']),
      descripcion: json['descripcion']?.toString(),
      activo: json['activo'] == true,
      creadoEn: parseApiDateTime(json['creado_en'] as String),
      actualizadoEn: parseApiDateTime(json['actualizado_en'] as String),
    );
  }
}

/// Payload para `POST /api/v1/panelas`.
///
/// Nunca incluye `stock_actual`: toda panela inicia con stock `0.00` y solo
/// aumenta mediante producción o ajustes de inventario.
class CreatePanelaRequest {
  const CreatePanelaRequest({
    required this.nombre,
    required this.tipo,
    required this.presentacion,
    required this.precioUnitario,
    this.descripcion,
  });

  final String nombre;
  final TipoPanela tipo;
  final String presentacion;
  final double precioUnitario;
  final String? descripcion;

  Map<String, dynamic> toJson() {
    final trimmedDesc = descripcion?.trim();
    return {
      'nombre': nombre.trim(),
      'tipo': tipo.apiValue,
      'presentacion': presentacion.trim(),
      'precio_unitario': formatDecimalForApi(precioUnitario),
      if (trimmedDesc != null && trimmedDesc.isNotEmpty)
        'descripcion': trimmedDesc,
    };
  }
}

/// Payload para `PUT /api/v1/panelas/{id}`.
///
/// Todos los campos son opcionales y nunca incluye `stock_actual` (regla de
/// negocio del backend).
class UpdatePanelaRequest {
  const UpdatePanelaRequest({
    this.nombre,
    this.tipo,
    this.presentacion,
    this.precioUnitario,
    this.descripcion,
    this.activo,
  });

  final String? nombre;
  final TipoPanela? tipo;
  final String? presentacion;
  final double? precioUnitario;
  final String? descripcion;
  final bool? activo;

  Map<String, dynamic> toJson() {
    return {
      if (nombre != null) 'nombre': nombre!.trim(),
      if (tipo != null) 'tipo': tipo!.apiValue,
      if (presentacion != null) 'presentacion': presentacion!.trim(),
      if (precioUnitario != null)
        'precio_unitario': formatDecimalForApi(precioUnitario!),
      if (descripcion != null) 'descripcion': descripcion!.trim(),
      if (activo != null) 'activo': activo,
    };
  }
}
