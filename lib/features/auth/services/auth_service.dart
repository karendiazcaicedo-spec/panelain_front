import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';
import '../models/login_response.dart';
import '../models/rol_usuario.dart';
import '../models/usuario.dart';

/// Servicio de autenticación, sesiones y administración de usuarios (`/auth`).
class AuthService {
  AuthService({
    required ApiClient apiClient,
    required TokenStorage tokenStorage,
  })  : _apiClient = apiClient,
        _tokenStorage = tokenStorage;

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  Future<Usuario> register({
    required String nombre,
    required String correo,
    required String password,
  }) async {
    final data = await _apiClient.post(
      '/auth/register',
      authenticated: false,
      body: {
        'nombre': nombre.trim(),
        'correo': correo.trim(),
        'password': password,
      },
    );
    return Usuario.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<LoginResponse> login({
    required String correo,
    required String password,
  }) async {
    final data = await _apiClient.post(
      '/auth/login',
      authenticated: false,
      body: {
        'correo': correo.trim(),
        'password': password,
      },
    );
    final response = LoginResponse.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
    await _tokenStorage.saveToken(response.accessToken);
    return response;
  }

  /// Cierra la sesión en el servidor y siempre limpia el token local.
  Future<void> logout() async {
    try {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        await _apiClient.post('/auth/logout');
      }
    } finally {
      await _tokenStorage.deleteToken();
    }
  }

  Future<Usuario> getMe() async {
    final data = await _apiClient.get('/auth/me');
    return Usuario.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<List<Usuario>> getUsuarios() async {
    final data = await _apiClient.get('/auth/usuarios');
    final list = data as List<dynamic>;
    return list
        .map((item) => Usuario.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<Usuario> cambiarRol({
    required int usuarioId,
    required RolUsuario rol,
  }) async {
    final data = await _apiClient.patch(
      '/auth/usuarios/$usuarioId/rol',
      body: {'rol': rol.apiValue},
    );
    return Usuario.fromJson(Map<String, dynamic>.from(data as Map));
  }

  Future<Usuario> cambiarEstado({
    required int usuarioId,
    required bool activo,
  }) async {
    final data = await _apiClient.patch(
      '/auth/usuarios/$usuarioId/estado',
      body: {'activo': activo},
    );
    return Usuario.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
