import '../../../core/utils/parsers.dart';
import 'usuario.dart';

/// Respuesta de `POST /api/v1/auth/login`.
class LoginResponse {
  const LoginResponse({
    required this.accessToken,
    required this.tokenType,
    required this.expiraEn,
    required this.usuario,
  });

  final String accessToken;
  final String tokenType;
  final DateTime expiraEn;
  final Usuario usuario;

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      accessToken: json['access_token'] as String,
      tokenType: json['token_type']?.toString() ?? 'bearer',
      expiraEn: parseApiDateTime(json['expira_en'] as String),
      usuario: Usuario.fromJson(
        Map<String, dynamic>.from(json['usuario'] as Map),
      ),
    );
  }
}
