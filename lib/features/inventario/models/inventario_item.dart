import '../../../core/utils/parsers.dart';
import '../../panelas/models/tipo_panela.dart';

/// Elemento del listado de stock actual (`GET /api/v1/inventario`).
class InventarioItem {
  const InventarioItem({
    required this.id,
    required this.nombre,
    required this.tipo,
    required this.presentacion,
    required this.precioUnitario,
    required this.stockActual,
    required this.actualizadoEn,
  });

  final int id;
  final String nombre;
  final TipoPanela tipo;
  final String presentacion;
  final double precioUnitario;
  final double stockActual;
  final DateTime actualizadoEn;

  double get valorTotal => precioUnitario * stockActual;

  factory InventarioItem.fromJson(Map<String, dynamic> json) {
    return InventarioItem(
      id: (json['id'] as num).toInt(),
      nombre: json['nombre']?.toString() ?? '',
      tipo: TipoPanela.fromApi(json['tipo']?.toString() ?? 'OTRA'),
      presentacion: json['presentacion']?.toString() ?? '',
      precioUnitario: parseDecimal(json['precio_unitario']),
      stockActual: parseDecimal(json['stock_actual']),
      actualizadoEn: parseApiDateTime(json['actualizado_en'] as String),
    );
  }
}
