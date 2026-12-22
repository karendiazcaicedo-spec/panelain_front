import 'package:intl/intl.dart';

final DateFormat _apiDateFormat = DateFormat('yyyy-MM-dd');
final DateFormat _displayDateFormat = DateFormat('dd/MM/yyyy');
final DateFormat _displayDateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');

/// Convierte un campo decimal proveniente de FastAPI/Pydantic v2 a `double`.
///
/// FastAPI serializa `Decimal` como `String` (ej. `"4500.00"`), por lo que
/// nunca se debe hacer cast directo `(value as num).toDouble()`.
double parseDecimal(dynamic value) {
  if (value is num) {
    return value.toDouble();
  }
  if (value is String) {
    final normalized = value.trim().replaceAll(',', '.');
    if (normalized.isEmpty) {
      throw const FormatException('El valor decimal está vacío.');
    }
    return double.parse(normalized);
  }
  throw FormatException('Valor decimal inválido: $value');
}

/// Intenta convertir un valor (incluyendo entrada de usuario con coma o punto)
/// a `double`. Retorna `null` si no es válido.
double? tryParseDecimal(dynamic value) {
  if (value == null) return null;
  if (value is num) return value.toDouble();
  if (value is String) {
    final normalized = value.trim().replaceAll(',', '.');
    if (normalized.isEmpty) return null;
    return double.tryParse(normalized);
  }
  return null;
}

/// Formatea un `double` como cadena decimal con 2 decimales para enviar al API.
String formatDecimalForApi(double value) => value.toStringAsFixed(2);

/// Parsea una fecha/hora ISO 8601 UTC retornada por el backend a hora local.
DateTime parseApiDateTime(String value) => DateTime.parse(value).toLocal();

/// Parsea una fecha en formato `YYYY-MM-DD`.
DateTime parseApiDate(String value) => DateTime.parse(value);

/// Formatea un [DateTime] al formato `YYYY-MM-DD` requerido por el backend.
String toApiDate(DateTime date) => _apiDateFormat.format(date);

/// Formatea una fecha para visualización (`dd/MM/yyyy`).
String formatDate(DateTime date) => _displayDateFormat.format(date);

/// Formatea fecha y hora para visualización (`dd/MM/yyyy HH:mm`).
String formatDateTime(DateTime date) => _displayDateTimeFormat.format(date);

/// Formatea un monto en pesos colombianos sin requerir `initializeDateFormatting`.
String formatCurrency(double amount) {
  final hasDecimals = (amount - amount.truncateToDouble()).abs() > 0.001;
  final formatter = NumberFormat.currency(
    locale: 'es_CO',
    symbol: r'$',
    decimalDigits: hasDecimals ? 2 : 0,
  );
  return formatter.format(amount);
}

/// Formatea una cantidad evitando `.00` cuando es entera.
String formatQuantity(double value) {
  if ((value - value.roundToDouble()).abs() < 0.001) {
    return value.round().toString();
  }
  return value.toStringAsFixed(2);
}
