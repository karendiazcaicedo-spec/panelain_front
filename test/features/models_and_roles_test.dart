import 'package:flutter_test/flutter_test.dart';
import 'package:mi_primera_app/features/auth/models/login_response.dart';
import 'package:mi_primera_app/features/auth/models/rol_usuario.dart';
import 'package:mi_primera_app/features/inventario/models/inventario_item.dart';
import 'package:mi_primera_app/features/inventario/models/movimiento_inventario.dart';
import 'package:mi_primera_app/features/inventario/models/tipo_movimiento.dart';
import 'package:mi_primera_app/features/panelas/models/panela.dart';
import 'package:mi_primera_app/features/panelas/models/tipo_panela.dart';
import 'package:mi_primera_app/features/produccion/models/produccion.dart';

void main() {
  group('Matriz de permisos RolUsuario', () {
    test('ADMIN tiene todos los permisos', () {
      const rol = RolUsuario.admin;
      expect(rol.canManageUsers, isTrue);
      expect(rol.canViewPanelas, isTrue);
      expect(rol.canManagePanelas, isTrue);
      expect(rol.canAccessProduccion, isTrue);
      expect(rol.canAccessInventario, isTrue);
      expect(rol.canCreateAjuste, isTrue);
    });

    test('JEFE_PRODUCCION no gestiona usuarios pero accede a todo lo operativo',
        () {
      const rol = RolUsuario.jefeProduccion;
      expect(rol.canManageUsers, isFalse);
      expect(rol.canViewPanelas, isTrue);
      expect(rol.canManagePanelas, isTrue);
      expect(rol.canAccessProduccion, isTrue);
      expect(rol.canAccessInventario, isTrue);
      expect(rol.canCreateAjuste, isTrue);
    });

    test('OPERARIO ve panelas y producción, no inventario ni usuarios', () {
      const rol = RolUsuario.operario;
      expect(rol.canManageUsers, isFalse);
      expect(rol.canViewPanelas, isTrue);
      expect(rol.canManagePanelas, isFalse);
      expect(rol.canAccessProduccion, isTrue);
      expect(rol.canAccessInventario, isFalse);
      expect(rol.canCreateAjuste, isFalse);
    });

    test('VENDEDOR ve panelas e inventario, no producción ni ajustes', () {
      const rol = RolUsuario.vendedor;
      expect(rol.canManageUsers, isFalse);
      expect(rol.canViewPanelas, isTrue);
      expect(rol.canManagePanelas, isFalse);
      expect(rol.canAccessProduccion, isFalse);
      expect(rol.canAccessInventario, isTrue);
      expect(rol.canCreateAjuste, isFalse);
    });
  });

  group('Modelos JSON exactos de GUIA_API_FLUTTER.md', () {
    test('LoginResponse y Usuario', () {
      final res = LoginResponse.fromJson({
        'access_token': 'eyJhbGciOiJIUzI1NiIs...',
        'token_type': 'bearer',
        'expira_en': '2026-12-20T06:00:00Z',
        'usuario': {
          'id': 1,
          'nombre': 'Administrador Panelapro',
          'correo': 'admin@panelapro.com',
          'rol': 'ADMIN',
          'activo': true,
          'creado_en': '2026-12-19T21:00:00Z',
        },
      });
      expect(res.accessToken, 'eyJhbGciOiJIUzI1NiIs...');
      expect(res.usuario.rol, RolUsuario.admin);
      expect(res.usuario.activo, isTrue);
    });

    test('Panela parsea Decimal en String y requests nunca envían stock_actual',
        () {
      final panela = Panela.fromJson({
        'id': 1,
        'nombre': 'Panela en bloque tradicional',
        'tipo': 'BLOQUE',
        'presentacion': '500g',
        'precio_unitario': '4500.00',
        'stock_actual': '100.50',
        'descripcion': 'Panela artesanal tradicional en bloque de 500 gramos.',
        'activo': true,
        'creado_en': '2026-12-19T21:00:00Z',
        'actualizado_en': '2026-12-19T21:00:00Z',
      });
      expect(panela.tipo, TipoPanela.bloque);
      expect(panela.precioUnitario, 4500.0);
      expect(panela.stockActual, 100.5);

      final createJson = const CreatePanelaRequest(
        nombre: 'Panela bloque especial',
        tipo: TipoPanela.bloque,
        presentacion: '500g',
        precioUnitario: 4800,
      ).toJson();
      expect(createJson.containsKey('stock_actual'), isFalse);
      expect(createJson['precio_unitario'], '4800.00');

      final updateJson = const UpdatePanelaRequest(
        precioUnitario: 5000,
        descripcion: 'Nuevo empaque biodegradable',
      ).toJson();
      expect(updateJson.containsKey('stock_actual'), isFalse);
      expect(updateJson.containsKey('nombre'), isFalse);
      expect(updateJson['precio_unitario'], '5000.00');
    });

    test('Produccion y RegistrarProduccionRequest', () {
      final prod = Produccion.fromJson({
        'id': 1,
        'panela_id': 1,
        'panela_nombre': 'Panela en bloque tradicional',
        'panela_tipo': 'BLOQUE',
        'panela_presentacion': '500g',
        'usuario_id': 2,
        'usuario_nombre': 'Juan Pérez',
        'lote': 'LOTE-2026-001',
        'fecha': '2026-12-19',
        'cantidad': '120.00',
        'observaciones': 'Molienda de la mañana',
        'creado_en': '2026-12-19T22:15:00Z',
      });
      expect(prod.cantidad, 120.0);
      expect(prod.panelaTipo, TipoPanela.bloque);
      expect(prod.fecha.year, 2026);

      final body = RegistrarProduccionRequest(
        panelaId: 1,
        lote: 'LOTE-2026-001',
        fecha: DateTime(2026, 12, 19),
        cantidad: 120,
        observaciones: 'Molienda de la mañana',
      ).toJson();
      expect(body['fecha'], '2026-12-19');
      expect(body['cantidad'], '120.00');
    });

    test('InventarioItem y MovimientoInventario con produccion_id null', () {
      final item = InventarioItem.fromJson({
        'id': 1,
        'nombre': 'Panela en bloque tradicional',
        'tipo': 'BLOQUE',
        'presentacion': '500g',
        'precio_unitario': '4500.00',
        'stock_actual': '120.00',
        'actualizado_en': '2026-12-19T22:15:00Z',
      });
      expect(item.valorTotal, 540000.0);

      final mov = MovimientoInventario.fromJson({
        'id': 2,
        'panela_id': 1,
        'panela_nombre': 'Panela en bloque tradicional',
        'panela_tipo': 'BLOQUE',
        'panela_presentacion': '500g',
        'usuario_id': 1,
        'usuario_nombre': 'Admin',
        'produccion_id': null,
        'tipo': 'AJUSTE_SALIDA',
        'cantidad': '5.00',
        'stock_anterior': '120.00',
        'stock_nuevo': '115.00',
        'motivo': 'Empaques dañados en bodega',
        'fecha': '2026-12-19T23:00:00Z',
      });
      expect(mov.produccionId, isNull);
      expect(mov.tipo, TipoMovimiento.ajusteSalida);
      expect(mov.tipo.isEntrada, isFalse);
      expect(mov.stockAnterior, 120.0);
      expect(mov.stockNuevo, 115.0);
    });
  });
}
