// (nuevo) Prueba E2E: Login exitoso con admin@rejuega.app
// (nuevo) Valida que el usuario pueda ingresar y ver el Home
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:rejuega_flutter/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Login E2E', () {
    testWidgets('admin@rejuega.app puede hacer login y ver el Home', (tester) async {
      // (nuevo) Lanzar la app real
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // (nuevo) Esperar a que cargue la pantalla de login
      expect(find.text('Iniciar sesión'), findsOneWidget);

      // (nuevo) Escribir credenciales
      await tester.enterText(
        find.byType(TextField).first,
        'admin@rejuega.app',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'Admin123',  // ← Reemplaza con la contraseña real
      );

      // (nuevo) Tocar el botón de login
      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // (nuevo) Verificar que estamos en el Home
      expect(find.text('Inicio'), findsWidgets);
      expect(find.text('ReJuega'), findsWidgets);
    });
  });
}