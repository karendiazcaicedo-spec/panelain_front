import '../../../core/utils/parsers.dart';
import 'rol_usuario.dart';

/// Modelo `UsuarioResponse` del backend Panelain.
class Usuario {
  const Usuario({
    required this.id,
    required this.nombre,
    required this.correo,
    required this.rol,
    required this.activo,
    required this.creadoEn,
  });

  final int id;
  final String nombre;
  final String correo;
  final RolUsuario rol;
  final bool activo;
  final DateTime creadoEn;

  factory Usuario.fromJson(Map<String, dynamic> json) {
    return Usuario(
      id: (json['id'] as num).toInt(),
      nombre: json['nombre']?.toString() ?? '',
      correo: json['correo']?.toString() ?? '',
      rol: RolUsuario.fromApi(json['rol']?.toString() ?? 'OPERARIO'),
      activo: json['activo'] == true,
      creadoEn: parseApiDateTime(json['creado_en'] as String),
    );
  }
}
