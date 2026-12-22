import 'package:flutter/foundation.dart';

import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import '../models/usuario.dart';
import 'auth_service.dart';

/// Estado posible al restaurar la sesión desde el Splash Screen.
enum SessionRestoreStatus {
  authenticated,
  unauthenticated,
  networkError,
}

class SessionRestoreResult {
  const SessionRestoreResult._(this.status, {this.message});

  const SessionRestoreResult.authenticated()
      : this._(SessionRestoreStatus.authenticated);

  const SessionRestoreResult.unauthenticated()
      : this._(SessionRestoreStatus.unauthenticated);

  const SessionRestoreResult.networkError(String message)
      : this._(SessionRestoreStatus.networkError, message: message);

  final SessionRestoreStatus status;
  final String? message;
}

/// Controlador de sesión compartida de la aplicación.
class SessionController extends ChangeNotifier {
  SessionController({
    required AuthService authService,
    required TokenStorage tokenStorage,
    VoidCallback? onSessionExpired,
  })  : _authService = authService,
        _tokenStorage = tokenStorage,
        _onSessionExpired = onSessionExpired;

  final AuthService _authService;
  final TokenStorage _tokenStorage;
  VoidCallback? _onSessionExpired;

  Usuario? _currentUser;
  bool _handlingUnauthorized = false;
  bool _isLoggingOut = false;

  Usuario? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;

  void setOnSessionExpired(VoidCallback? callback) {
    _onSessionExpired = callback;
  }

  Future<SessionRestoreResult> restoreSession() async {
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) {
      _currentUser = null;
      notifyListeners();
      return const SessionRestoreResult.unauthenticated();
    }

    try {
      final user = await _authService.getMe();
      _currentUser = user;
      notifyListeners();
      return const SessionRestoreResult.authenticated();
    } on ApiException catch (e) {
      if (e.isUnauthorized) {
        await _tokenStorage.deleteToken();
        _currentUser = null;
        notifyListeners();
        return const SessionRestoreResult.unauthenticated();
      }
      return SessionRestoreResult.networkError(e.message);
    }
  }

  Future<Usuario> login({
    required String correo,
    required String password,
  }) async {
    final response = await _authService.login(
      correo: correo,
      password: password,
    );
    _currentUser = response.usuario;
    notifyListeners();
    return response.usuario;
  }

  Future<Usuario> refreshProfile() async {
    final user = await _authService.getMe();
    _currentUser = user;
    notifyListeners();
    return user;
  }

  Future<void> logout() async {
    _isLoggingOut = true;
    try {
      await _authService.logout();
    } on ApiException {
      // Aunque el servidor falle (ej. token expirado), el token local ya se borró.
    } finally {
      _currentUser = null;
      _isLoggingOut = false;
      notifyListeners();
    }
  }

  Future<void> clearLocalSession() async {
    await _tokenStorage.deleteToken();
    _currentUser = null;
    notifyListeners();
  }

  /// Invocado por [ApiClient] cuando una ruta protegida responde `401`.
  Future<void> handleUnauthorized() async {
    if (_handlingUnauthorized || _isLoggingOut) {
      return;
    }
    _handlingUnauthorized = true;
    try {
      final hadSession = _currentUser != null;
      await _tokenStorage.deleteToken();
      _currentUser = null;
      notifyListeners();
      if (hadSession) {
        _onSessionExpired?.call();
      }
    } finally {
      _handlingUnauthorized = false;
    }
  }
}
