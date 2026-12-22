/// Tipos oficiales de panela soportados por el backend Panelain.
enum TipoPanela {
  bloque('BLOQUE', 'Bloque'),
  pulverizada('PULVERIZADA', 'Pulverizada'),
  liquida('LIQUIDA', 'Líquida'),
  otra('OTRA', 'Otra');

  const TipoPanela(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static TipoPanela fromApi(String value) {
    final normalized = value.trim().toUpperCase();
    return TipoPanela.values.firstWhere(
      (tipo) => tipo.apiValue == normalized,
      orElse: () => TipoPanela.otra,
    );
  }
}
