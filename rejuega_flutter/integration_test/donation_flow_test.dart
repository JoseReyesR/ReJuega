// (nuevo) Prueba E2E: Flujo de donación accesible
// (nuevo) Valida que el botón "Donar" esté visible y funcional
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:rejuega_flutter/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('Donation Flow E2E', () {
    testWidgets('El botón de donar está visible en el Home', (tester) async {
      // (nuevo) Lanzar la app real
      app.main();
      await tester.pumpAndSettle(const Duration(seconds: 3));

      // (nuevo) Hacer login primero (mismo flujo que login_flow_test)
      await tester.enterText(
        find.byType(TextField).first,
        'admin@rejuega.app',
      );
      await tester.enterText(
        find.byType(TextField).at(1),
        'Admin123',  // ← Reemplaza con la contraseña real
      );
      await tester.tap(find.text('Iniciar sesión'));
      await tester.pumpAndSettle(const Duration(seconds: 5));

      // (nuevo) Verificar que el botón "Donar" o "Registrar juguete" existe
      // (nuevo) Ajusta el texto según lo que tengas en tu app
      expect(
        find.textContaining('Donar'),
        findsWidgets,
        reason: 'El botón de donar debe estar visible',
      );
    });
  });
}