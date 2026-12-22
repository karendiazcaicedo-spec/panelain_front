import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mi_primera_app/core/network/api_client.dart';
import 'package:mi_primera_app/core/network/api_exception.dart';
import 'package:mi_primera_app/core/storage/token_storage.dart';

void main() {
  group('ApiClient', () {
    test('decodifica UTF-8 correctamente aunque falte charset en header',
        () async {
      final storage = InMemoryTokenStorage(initialToken: 'tok-123');
      final mockClient = MockClient((request) async {
        expect(request.headers['Authorization'], 'Bearer tok-123');
        expect(request.headers['Accept'], 'application/json');
        return http.Response.bytes(
          utf8.encode(jsonEncode({'nombre': 'Producción Cañaveral Pérez'})),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final client = ApiClient(
        tokenStorage: storage,
        httpClient: mockClient,
        baseUrl: 'http://test.local/api/v1',
      );

      final result = await client.get('/panelas/1') as Map<String, dynamic>;
      expect(result['nombre'], 'Producción Cañaveral Pérez');
    });

    test('omite header Authorization cuando authenticated es false', () async {
      final storage = InMemoryTokenStorage(initialToken: 'tok-secreto');
      final mockClient = MockClient((request) async {
        expect(request.headers.containsKey('Authorization'), isFalse);
        return http.Response(jsonEncode({'ok': true}), 200);
      });

      final client = ApiClient(
        tokenStorage: storage,
        httpClient: mockClient,
        baseUrl: 'http://test.local/api/v1',
      );

      await client.post('/auth/login', body: {}, authenticated: false);
    });

    test('401 en ruta autenticada dispara onUnauthorized', () async {
      var unauthorizedCalls = 0;
      final storage = InMemoryTokenStorage(initialToken: 'expired-token');
      final mockClient = MockClient((request) async {
        return http.Response.bytes(
          utf8.encode(jsonEncode({'detail': 'Sesión cerrada'})),
          401,
          headers: {'content-type': 'application/json'},
        );
      });

      final client = ApiClient(
        tokenStorage: storage,
        httpClient: mockClient,
        baseUrl: 'http://test.local/api/v1',
        onUnauthorized: () async {
          unauthorizedCalls++;
        },
      );

      await expectLater(
        () => client.get('/auth/me'),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.message, 'message', 'Sesión cerrada'),
        ),
      );
      expect(unauthorizedCalls, 1);
    });

    test('401 en ruta pública NO dispara onUnauthorized', () async {
      var unauthorizedCalls = 0;
      final storage = InMemoryTokenStorage();
      final mockClient = MockClient((request) async {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({'detail': 'Correo o contraseña incorrectos.'}),
          ),
          401,
          headers: {'content-type': 'application/json'},
        );
      });

      final client = ApiClient(
        tokenStorage: storage,
        httpClient: mockClient,
        baseUrl: 'http://test.local/api/v1',
        onUnauthorized: () async {
          unauthorizedCalls++;
        },
      );

      await expectLater(
        () => client.post('/auth/login', body: {}, authenticated: false),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            'Correo o contraseña incorrectos.',
          ),
        ),
      );
      expect(unauthorizedCalls, 0);
    });

    test('parsea errores 400, 403, 404, 409 con detail string', () async {
      for (final code in [400, 403, 404, 409]) {
        final mockClient = MockClient((_) async {
          return http.Response.bytes(
            utf8.encode(jsonEncode({'detail': 'Error código $code'})),
            code,
            headers: {'content-type': 'application/json'},
          );
        });
        final client = ApiClient(
          tokenStorage: InMemoryTokenStorage(),
          httpClient: mockClient,
          baseUrl: 'http://test.local/api/v1',
        );

        await expectLater(
          () => client.get('/recurso'),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, 'statusCode', code)
                .having((e) => e.message, 'message', 'Error código $code'),
          ),
        );
      }
    });

    test('parsea error 422 Pydantic v2 con lista de detalles', () async {
      final mockClient = MockClient((_) async {
        return http.Response(
          jsonEncode({
            'detail': [
              {
                'loc': ['body', 'cantidad'],
                'msg': 'Input should be greater than 0',
                'type': 'greater_than',
              },
              {
                'loc': ['body', 'motivo'],
                'msg': 'String should have at least 3 characters',
                'type': 'string_too_short',
              },
            ],
          }),
          422,
          headers: {'content-type': 'application/json'},
        );
      });

      final client = ApiClient(
        tokenStorage: InMemoryTokenStorage(),
        httpClient: mockClient,
        baseUrl: 'http://test.local/api/v1',
      );

      try {
        await client.post('/inventario/ajustes', body: {});
        fail('Debió lanzar ApiException');
      } on ApiException catch (e) {
        expect(e.isValidationError, isTrue);
        expect(e.fieldErrors['cantidad'], 'Input should be greater than 0');
        expect(
          e.fieldErrors['motivo'],
          'String should have at least 3 characters',
        );
        expect(e.message, contains('cantidad: Input should be greater than 0'));
      }
    });

    test('detecta respuesta HTML inesperada', () async {
      final mockClient = MockClient((_) async {
        return http.Response('<html lang="es"><body>404</body></html>', 404);
      });
      final client = ApiClient(
        tokenStorage: InMemoryTokenStorage(),
        httpClient: mockClient,
        baseUrl: 'http://test.local/api/v1',
      );

      await expectLater(
        () => client.get('/panelas'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            contains('HTML'),
          ),
        ),
      );
    });
  });
}
