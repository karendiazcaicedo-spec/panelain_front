import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../storage/token_storage.dart';
import 'api_exception.dart';

/// Cliente HTTP centralizado para consumir la API REST Panelain.
///
/// Gestiona:
/// - Inyección automática del header `Authorization: Bearer <token>`.
/// - Decodificación explícita en UTF-8 para preservar tildes y `ñ`.
/// - Traducción uniforme de errores `400/401/403/404/409/422` y fallos de red.
/// - Notificación de sesión expirada/revocada (`401` en rutas autenticadas).
class ApiClient {
  ApiClient({
    required TokenStorage tokenStorage,
    http.Client? httpClient,
    String? baseUrl,
    Duration? timeout,
    Future<void> Function()? onUnauthorized,
  })  : _tokenStorage = tokenStorage,
        _httpClient = httpClient ?? http.Client(),
        _baseUrl = _normalizeBaseUrl(baseUrl ?? ApiConfig.baseUrl),
        _timeout = timeout ?? ApiConfig.requestTimeout,
        _onUnauthorized = onUnauthorized;

  final TokenStorage _tokenStorage;
  final http.Client _httpClient;
  final String _baseUrl;
  final Duration _timeout;
  final Future<void> Function()? _onUnauthorized;

  String get baseUrl => _baseUrl;

  Future<dynamic> get(
    String path, {
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) {
    return _send(
      method: 'GET',
      uri: _buildUri(path, queryParameters),
      authenticated: authenticated,
    );
  }

  Future<dynamic> getAbsolute(
    String url, {
    bool authenticated = false,
  }) {
    return _send(
      method: 'GET',
      uri: Uri.parse(url),
      authenticated: authenticated,
    );
  }

  Future<dynamic> post(
    String path, {
    Object? body,
    Map<String, String>? queryParameters,
    bool authenticated = true,
  }) {
    return _send(
      method: 'POST',
      uri: _buildUri(path, queryParameters),
      body: body,
      authenticated: authenticated,
    );
  }

  Future<dynamic> put(
    String path, {
    Object? body,
    bool authenticated = true,
  }) {
    return _send(
      method: 'PUT',
      uri: _buildUri(path),
      body: body,
      authenticated: authenticated,
    );
  }

  Future<dynamic> patch(
    String path, {
    Object? body,
    bool authenticated = true,
  }) {
    return _send(
      method: 'PATCH',
      uri: _buildUri(path),
      body: body,
      authenticated: authenticated,
    );
  }

  Future<dynamic> delete(
    String path, {
    bool authenticated = true,
  }) {
    return _send(
      method: 'DELETE',
      uri: _buildUri(path),
      authenticated: authenticated,
    );
  }

  void close() {
    _httpClient.close();
  }

  Future<dynamic> _send({
    required String method,
    required Uri uri,
    Object? body,
    required bool authenticated,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
    };

    if (authenticated) {
      final token = await _tokenStorage.readToken();
      if (token != null && token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }

    String? encodedBody;
    if (body != null) {
      headers['Content-Type'] = 'application/json; charset=utf-8';
      encodedBody = jsonEncode(body);
    }

    late final http.Response response;
    try {
      response = await _executeRequest(
        method: method,
        uri: uri,
        headers: headers,
        encodedBody: encodedBody,
      ).timeout(_timeout);
    } on TimeoutException {
      throw const ApiException(
        message:
            'Tiempo de espera agotado. Verifica que el servidor esté encendido.',
        isNetworkError: true,
      );
    } on SocketException {
      throw ApiException(
        message:
            'No se pudo conectar con el servidor ($_baseUrl). Verifica tu red.',
        isNetworkError: true,
      );
    } on http.ClientException {
      throw ApiException(
        message:
            'No se pudo conectar con el servidor ($_baseUrl). Verifica tu conexión.',
        isNetworkError: true,
      );
    }

    final rawBody = utf8.decode(response.bodyBytes).trim();

    if (rawBody.startsWith('<')) {
      throw ApiException(
        statusCode: response.statusCode,
        message:
            'El servidor devolvió HTML en lugar de JSON. Verifica la URL de la API.',
      );
    }

    dynamic decoded;
    if (rawBody.isNotEmpty) {
      try {
        decoded = jsonDecode(rawBody);
      } on FormatException {
        if (response.statusCode >= 200 && response.statusCode < 300) {
          throw ApiException(
            statusCode: response.statusCode,
            message: 'La respuesta del servidor no tiene un formato JSON válido.',
          );
        }
        decoded = null;
      }
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      return decoded;
    }

    if (response.statusCode == 401 && authenticated) {
      await _onUnauthorized?.call();
    }

    throw _buildApiException(response.statusCode, decoded);
  }

  Future<http.Response> _executeRequest({
    required String method,
    required Uri uri,
    required Map<String, String> headers,
    String? encodedBody,
  }) {
    switch (method) {
      case 'GET':
        return _httpClient.get(uri, headers: headers);
      case 'POST':
        return _httpClient.post(uri, headers: headers, body: encodedBody);
      case 'PUT':
        return _httpClient.put(uri, headers: headers, body: encodedBody);
      case 'PATCH':
        return _httpClient.patch(uri, headers: headers, body: encodedBody);
      case 'DELETE':
        return _httpClient.delete(uri, headers: headers);
      default:
        throw UnsupportedError('Método HTTP no soportado: $method');
    }
  }

  Uri _buildUri(String path, [Map<String, String>? queryParameters]) {
    final normalizedPath = path.startsWith('/') ? path : '/$path';
    final uri = Uri.parse('$_baseUrl$normalizedPath');
    if (queryParameters == null || queryParameters.isEmpty) {
      return uri;
    }
    return uri.replace(queryParameters: queryParameters);
  }

  ApiException _buildApiException(int statusCode, dynamic decoded) {
    final fieldErrors = <String, String>{};
    String? detailMessage;

    if (decoded is Map<String, dynamic>) {
      final detail = decoded['detail'];
      if (detail is String && detail.trim().isNotEmpty) {
        detailMessage = detail.trim();
      } else if (detail is List) {
        final messages = <String>[];
        for (final item in detail) {
          if (item is Map<String, dynamic>) {
            final loc = item['loc'];
            final msg = item['msg']?.toString() ?? 'Valor inválido';
            final fieldName = (loc is List && loc.isNotEmpty)
                ? loc.last.toString()
                : 'campo';
            fieldErrors[fieldName] = msg;
            messages.add('$fieldName: $msg');
          }
        }
        if (messages.isNotEmpty) {
          detailMessage = messages.join('\n');
        }
      }
    }

    if (statusCode == 422) {
      return ApiException(
        statusCode: statusCode,
        message: detailMessage ??
            'Revisa los datos ingresados. Hay campos con formato inválido.',
        fieldErrors: fieldErrors,
      );
    }

    if (statusCode >= 500) {
      return ApiException(
        statusCode: statusCode,
        message: detailMessage ??
            'Ocurrió un error interno en el servidor. Intenta nuevamente.',
      );
    }

    final fallback = switch (statusCode) {
      400 => 'La solicitud no cumple las reglas de negocio.',
      401 => 'Tu sesión expiró o las credenciales son incorrectas.',
      403 => 'No tienes permisos para realizar esta acción.',
      404 => 'No se encontró el recurso solicitado.',
      409 => 'La operación entra en conflicto con los datos existentes.',
      _ => 'Error inesperado del servidor ($statusCode).',
    };

    return ApiException(
      statusCode: statusCode,
      message: detailMessage ?? fallback,
      fieldErrors: fieldErrors,
    );
  }

  static String _normalizeBaseUrl(String raw) {
    var result = raw.trim();
    while (result.endsWith('/')) {
      result = result.substring(0, result.length - 1);
    }
    return result;
  }
}
