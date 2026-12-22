import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mi_primera_app/core/network/api_client.dart';
import 'package:mi_primera_app/core/network/api_exception.dart';
import 'package:mi_primera_app/core/storage/token_storage.dart';
import 'package:mi_primera_app/features/auth/models/rol_usuario.dart';
import 'package:mi_primera_app/features/auth/services/auth_service.dart';
import 'package:mi_primera_app/features/inventario/models/movimiento_inventario.dart';
import 'package:mi_primera_app/features/inventario/models/tipo_movimiento.dart';
import 'package:mi_primera_app/features/inventario/services/inventario_service.dart';
import 'package:mi_primera_app/features/panelas/models/panela.dart';
import 'package:mi_primera_app/features/panelas/models/tipo_panela.dart';
import 'package:mi_primera_app/features/panelas/services/panela_service.dart';
import 'package:mi_primera_app/features/produccion/models/produccion.dart';
import 'package:mi_primera_app/features/produccion/services/produccion_service.dart';

void main() {
  const baseUrl = 'http://test.local/api/v1';

  group('AuthService', () {
    test('login guarda access_token y logout lo borra incluso si API falla',
        () async {
      final storage = InMemoryTokenStorage();
      final calls = <String>[];

      final client = ApiClient(
        tokenStorage: storage,
        baseUrl: baseUrl,
        httpClient: MockClient((request) async {
          calls.add('${request.method} ${request.url.path}');
          if (request.url.path.endsWith('/auth/login')) {
            return http.Response(
              jsonEncode({
                'access_token': 'jwt-token-xyz',
                'token_type': 'bearer',
                'expira_en': '2026-12-20T06:00:00Z',
                'usuario': {
                  'id': 1,
                  'nombre': 'Admin',
                  'correo': 'admin@panelapro.com',
                  'rol': 'ADMIN',
                  'activo': true,
                  'creado_en': '2026-12-19T21:00:00Z',
                },
              }),
              200,
            );
          }
          if (request.url.path.endsWith('/auth/logout')) {
            return http.Response(jsonEncode({'detail': 'Error'}), 500);
          }
          return http.Response('', 404);
        }),
      );

      final service = AuthService(apiClient: client, tokenStorage: storage);
      await service.login(
        correo: 'admin@panelapro.com',
        password: 'Password123!',
      );
      expect(await storage.readToken(), 'jwt-token-xyz');

      await expectLater(() => service.logout(), throwsA(isA<ApiException>()));
      expect(await storage.readToken(), isNull);
      expect(calls, ['POST /api/v1/auth/login', 'POST /api/v1/auth/logout']);
    });

    test('cambiarRol y cambiarEstado usan PATCH con payload exacto', () async {
      final bodies = <String, Map<String, dynamic>>{};
      final client = ApiClient(
        tokenStorage: InMemoryTokenStorage(initialToken: 'tok'),
        baseUrl: baseUrl,
        httpClient: MockClient((request) async {
          expect(request.method, 'PATCH');
          bodies[request.url.path] =
              jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            jsonEncode({
              'id': 2,
              'nombre': 'Juan',
              'correo': 'juan@panelapro.com',
              'rol': 'JEFE_PRODUCCION',
              'activo': false,
              'creado_en': '2026-12-19T21:00:00Z',
            }),
            200,
          );
        }),
      );

      final service = AuthService(
        apiClient: client,
        tokenStorage: InMemoryTokenStorage(initialToken: 'tok'),
      );
      await service.cambiarRol(usuarioId: 2, rol: RolUsuario.jefeProduccion);
      await service.cambiarEstado(usuarioId: 2, activo: false);

      expect(
        bodies['/api/v1/auth/usuarios/2/rol'],
        {'rol': 'JEFE_PRODUCCION'},
      );
      expect(bodies['/api/v1/auth/usuarios/2/estado'], {'activo': false});
    });
  });

  group('PanelaService', () {
    test('envía query params, PUT sin stock_actual y DELETE borrado lógico',
        () async {
      final client = ApiClient(
        tokenStorage: InMemoryTokenStorage(initialToken: 'tok'),
        baseUrl: baseUrl,
        httpClient: MockClient((request) async {
          final sample = {
            'id': 1,
            'nombre': 'Panela bloque',
            'tipo': 'BLOQUE',
            'presentacion': '500g',
            'precio_unitario': '4500.00',
            'stock_actual': '10.00',
            'descripcion': 'Tradicional',
            'activo': request.method != 'DELETE',
            'creado_en': '2026-12-19T21:00:00Z',
            'actualizado_en': '2026-12-19T21:00:00Z',
          };

          if (request.method == 'GET') {
            expect(request.url.queryParameters['tipo'], 'BLOQUE');
            expect(request.url.queryParameters['buscar'], '500g');
            expect(request.url.queryParameters['incluir_inactivas'], 'true');
            return http.Response(jsonEncode([sample]), 200);
          }

          if (request.method == 'PUT') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body.containsKey('stock_actual'), isFalse);
            expect(body['precio_unitario'], '5000.00');
            return http.Response(jsonEncode(sample), 200);
          }

          if (request.method == 'DELETE') {
            return http.Response(jsonEncode(sample), 200);
          }

          return http.Response('', 404);
        }),
      );

      final service = PanelaService(client);
      final list = await service.listar(
        tipo: TipoPanela.bloque,
        buscar: '500g',
        incluirInactivas: true,
      );
      expect(list.length, 1);

      await service.actualizar(
        1,
        const UpdatePanelaRequest(precioUnitario: 5000),
      );

      final deactivated = await service.desactivar(1);
      expect(deactivated.activo, isFalse);
    });
  });

  group('ProduccionService', () {
    test('POST envía fecha YYYY-MM-DD y GET envía filtros', () async {
      final client = ApiClient(
        tokenStorage: InMemoryTokenStorage(initialToken: 'tok'),
        baseUrl: baseUrl,
        httpClient: MockClient((request) async {
          final sample = {
            'id': 1,
            'panela_id': 1,
            'panela_nombre': 'Panela bloque',
            'panela_tipo': 'BLOQUE',
            'panela_presentacion': '500g',
            'usuario_id': 2,
            'usuario_nombre': 'Juan',
            'lote': 'LOTE-2026-001',
            'fecha': '2026-12-19',
            'cantidad': '120.00',
            'observaciones': null,
            'creado_en': '2026-12-19T22:15:00Z',
          };

          if (request.method == 'POST') {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            expect(body['fecha'], '2026-12-19');
            expect(body['cantidad'], '120.00');
            return http.Response(jsonEncode(sample), 201);
          }

          expect(request.url.queryParameters['fecha_desde'], '2026-12-01');
          expect(request.url.queryParameters['fecha_hasta'], '2026-12-19');
          expect(request.url.queryParameters['lote'], 'LOTE-2026');
          expect(request.url.queryParameters['panela_id'], '1');
          return http.Response(jsonEncode([sample]), 200);
        }),
      );

      final service = ProduccionService(client);
      final created = await service.registrar(
        RegistrarProduccionRequest(
          panelaId: 1,
          lote: 'LOTE-2026-001',
          fecha: DateTime(2026, 12, 19),
          cantidad: 120,
        ),
      );
      expect(created.cantidad, 120.0);

      final list = await service.listar(
        fechaDesde: DateTime(2026, 12, 1),
        fechaHasta: DateTime(2026, 12, 19),
        lote: 'LOTE-2026',
        panelaId: 1,
      );
      expect(list.length, 1);
    });
  });

  group('InventarioService', () {
    test('GET stock/movimientos y manejo 409 stock insuficiente en ajuste',
        () async {
      final client = ApiClient(
        tokenStorage: InMemoryTokenStorage(initialToken: 'tok'),
        baseUrl: baseUrl,
        httpClient: MockClient((request) async {
          if (request.url.path == '/api/v1/inventario') {
            expect(request.url.queryParameters['solo_con_stock'], 'true');
            return http.Response(
              jsonEncode([
                {
                  'id': 1,
                  'nombre': 'Panela',
                  'tipo': 'BLOQUE',
                  'presentacion': '500g',
                  'precio_unitario': '4500.00',
                  'stock_actual': '3.00',
                  'actualizado_en': '2026-12-19T22:15:00Z',
                },
              ]),
              200,
            );
          }

          if (request.url.path == '/api/v1/inventario/movimientos') {
            expect(request.url.queryParameters['panela_id'], '1');
            expect(request.url.queryParameters['tipo'], 'AJUSTE_SALIDA');
            expect(request.url.queryParameters['limite'], '50');
            return http.Response(jsonEncode([]), 200);
          }

          if (request.url.path == '/api/v1/inventario/ajustes') {
            return http.Response.bytes(
              utf8.encode(
                jsonEncode({'detail': 'Stock insuficiente para la salida.'}),
              ),
              409,
              headers: {'content-type': 'application/json'},
            );
          }

          return http.Response('', 404);
        }),
      );

      final service = InventarioService(client);
      final stock = await service.obtenerStock(soloConStock: true);
      expect(stock.single.stockActual, 3.0);

      final movs = await service.obtenerMovimientos(
        panelaId: 1,
        tipo: TipoMovimiento.ajusteSalida,
        limite: 50,
      );
      expect(movs, isEmpty);

      await expectLater(
        () => service.registrarAjuste(
          const AjusteInventarioRequest(
            panelaId: 1,
            tipo: TipoAjuste.ajusteSalida,
            cantidad: 10,
            motivo: 'Merma bodega',
          ),
        ),
        throwsA(
          isA<ApiException>()
              .having((e) => e.isConflict, 'isConflict', isTrue)
              .having(
                (e) => e.message,
                'message',
                'Stock insuficiente para la salida.',
              ),
        ),
      );
    });
  });
}
