// (modificado) Logout de Firebase antes de cada test para garantizar estado inicial limpio.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:rejuega_flutter/main.dart' as app;
import 'package:rejuega_flutter/firebase_options.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // (nuevo) Logout antes de cada test para garantizar que el router vaya a /login
  setUp(() async {
    if (Firebase.apps.isNotEmpty) {
      await FirebaseAuth.instance.signOut();
    }
  });

  group('Login E2E', () {
    testWidgets(
      'admin@rejuega.app puede hacer login y ver el Home con drawer',
          (tester) async {
        // 1. Lanzar la app real
        app.main();
        await tester.pumpAndSettle(const Duration(seconds: 5));

        // 2. Verificar que estamos en la pantalla de login
        expect(find.text('Bienvenido a ReJuega'), findsOneWidget);
        expect(find.text('Iniciar sesión'), findsOneWidget);

        // 3. Escribir credenciales en los TextFormField
        final campos = find.byType(TextFormField);
        expect(campos, findsAtLeastNWidgets(2));

        await tester.enterText(campos.at(0), 'admin@rejuega.app');
        await tester.enterText(campos.at(1), 'Admin123'); // ⚠️ Reemplaza

        // 4. Tocar el botón de login
        await tester.tap(find.widgetWithText(FilledButton, 'Iniciar sesión'));
        await tester.pumpAndSettle(const Duration(seconds: 10));

        // 5. Verificar que llegamos al Home (FilterChips "Activas", "Cerradas", "Todas")
        expect(find.text('Activas'), findsOneWidget);
        expect(find.text('Cerradas'), findsOneWidget);
        expect(find.text('Todas'), findsOneWidget);

        // 6. Verificar que el AppBar existe
        expect(find.byType(AppBar), findsOneWidget);

        // 7. Abrir el drawer tocando el ícono de menú (hamburguesa)
        final menuButton = find.byIcon(Icons.menu);
        expect(menuButton, findsWidgets);

        await tester.tap(menuButton.first);
        await tester.pumpAndSettle(const Duration(seconds: 2));

        // 8. Verificar que el drawer se abrió (el correo del usuario está en el header)
        expect(find.textContaining('@rejuega.app'), findsWidgets);

        // 9. Scrollear hasta encontrar "Cerrar Sesión"
        await tester.scrollUntilVisible(
          find.text('Cerrar Sesión'),
          200,
          scrollable: find.byType(Scrollable).last,
        );

        expect(find.text('Cerrar Sesión'), findsOneWidget);
      },
    );
  });
}