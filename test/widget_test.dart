import 'package:flutter_test/flutter_test.dart';
import 'package:mi_primera_app/app.dart';
import 'package:mi_primera_app/core/di/app_dependencies.dart';
import 'package:mi_primera_app/core/storage/token_storage.dart';

void main() {
  testWidgets('Sin token guardado, SplashScreen redirige a LoginScreen',
      (WidgetTester tester) async {
    final dependencies = AppDependencies(
      tokenStorage: InMemoryTokenStorage(),
    );

    await tester.pumpWidget(PanelainApp(dependencies: dependencies));
    await tester.pumpAndSettle();

    expect(find.text('Panelain'), findsOneWidget);
    expect(find.text('Correo electrónico'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('¿No tienes cuenta? Regístrate'), findsOneWidget);

    dependencies.dispose();
  });
}
