/// Roles oficiales del backend Panelain y su matriz de permisos en la UI.
///
/// La visibilidad en Flutter mejora la experiencia de usuario, pero la seguridad
/// real siempre la aplica el backend (`403 Forbidden`).
enum RolUsuario {
  admin('ADMIN', 'Administrador'),
  jefeProduccion('JEFE_PRODUCCION', 'Jefe de Producción'),
  operario('OPERARIO', 'Operario'),
  vendedor('VENDEDOR', 'Vendedor');

  const RolUsuario(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static RolUsuario fromApi(String value) {
    final normalized = value.trim().toUpperCase();
    return RolUsuario.values.firstWhere(
      (rol) => rol.apiValue == normalized,
      orElse: () => RolUsuario.operario,
    );
  }

  /// Gestión de usuarios y roles (`RF6.2`). Solo `ADMIN`.
  bool get canManageUsers => this == RolUsuario.admin;

  /// Ver catálogo de panelas. Todos los roles autenticados.
  bool get canViewPanelas => true;

  /// Crear, editar o desactivar panelas. `ADMIN` y `JEFE_PRODUCCION`.
  bool get canManagePanelas =>
      this == RolUsuario.admin || this == RolUsuario.jefeProduccion;

  /// Registrar y consultar producción (`RF1.1`, `RF1.2`).
  bool get canAccessProduccion =>
      this == RolUsuario.admin ||
      this == RolUsuario.jefeProduccion ||
      this == RolUsuario.operario;

  /// Consultar inventario actual y movimientos (`RF2.1`).
  bool get canAccessInventario =>
      this == RolUsuario.admin ||
      this == RolUsuario.jefeProduccion ||
      this == RolUsuario.vendedor;

  /// Registrar ajustes manuales de inventario.
  bool get canCreateAjuste =>
      this == RolUsuario.admin || this == RolUsuario.jefeProduccion;
}
