/// Tipos de movimiento registrados en el historial auditable de inventario.
enum TipoMovimiento {
  entradaProduccion('ENTRADA_PRODUCCION', 'Entrada producción'),
  ajusteEntrada('AJUSTE_ENTRADA', 'Ajuste entrada'),
  ajusteSalida('AJUSTE_SALIDA', 'Ajuste salida');

  const TipoMovimiento(this.apiValue, this.label);

  final String apiValue;
  final String label;

  bool get isEntrada => this != TipoMovimiento.ajusteSalida;

  static TipoMovimiento fromApi(String value) {
    final normalized = value.trim().toUpperCase();
    return TipoMovimiento.values.firstWhere(
      (tipo) => tipo.apiValue == normalized,
      orElse: () => TipoMovimiento.ajusteEntrada,
    );
  }
}

/// Tipos permitidos al registrar un ajuste manual (`POST /inventario/ajustes`).
enum TipoAjuste {
  ajusteEntrada('AJUSTE_ENTRADA', 'Entrada (+)'),
  ajusteSalida('AJUSTE_SALIDA', 'Salida (-)');

  const TipoAjuste(this.apiValue, this.label);

  final String apiValue;
  final String label;
}
