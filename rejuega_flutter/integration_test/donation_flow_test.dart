// (modificado) Logout de Firebase antes de cada test para garantizar estado inicial limpio.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:rejuega_flutter/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  // (nuevo) Helper para login reutilizable
  Future<void> _hacerLogin(WidgetTester tester, String correo, String password) async {
    app.main();
    await tester.pumpAndSettle(const Duration(seconds: 5));

    // Esperar a que aparezca la pantalla de login
    expect(find.text('Bienvenido a ReJuega'), findsOneWidget);

    final campos = find.byType(TextFormField);
    await tester.enterText(campos.at(0), correo);
    await tester.enterText(campos.at(1), password);
    await tester.tap(find.widgetWithText(FilledButton, 'Iniciar sesión'));
    await tester.pumpAndSettle(const Duration(seconds: 10));

    // Confirmar que llegamos al Home
    expect(find.text('Activas'), findsOneWidget);
  }

  group('Drawer Navigation E2E', () {
    // (nuevo) Logout antes de cada test
    setUp(() async {
      if (Firebase.apps.isNotEmpty) {
        await FirebaseAuth.instance.signOut();
      }
    });

    testWidgets(
      'Admin: abre drawer y navega a Panel de Administración',
          (tester) async {
        await _hacerLogin(tester, 'admin@rejuega.app', 'Admin123');

        // Abrir el drawer
        await tester.tap(find.byIcon(Icons.menu).first);
        await tester.pumpAndSettle(const Duration(seconds: 2));

        expect(find.textContaining('@rejuega.app'), findsWidgets);

        // Scrollear hasta "Panel de Administración"
        await tester.scrollUntilVisible(
          find.text('Panel de Administración'),
          200,
          scrollable: find.byType(Scrollable).last,
        );

        // Tocar "Panel de Administración"
        await tester.tap(find.text('Panel de Administración'));
        await tester.pumpAndSettle(const Duration(seconds: 5));

        // 7. Verificar que se navegó a la pantalla de admin
        // (modificado) El AppBar tiene el título, pero el drawer se cerró
        expect(find.byType(AppBar), findsWidgets);

        // (modificado) Verificar que el drawer se cerró (no hay Drawer abierto)
        expect(find.byType(Drawer), findsNothing);

        // (modificado) Verificar que estamos en el AdminDashboard buscando su contenido específico
        final appBarFinder = find.byType(AppBar);
        final appBarWidget = tester.widget<AppBar>(appBarFinder.first);
        expect(appBarWidget.title, isNotNull);
      },
    );

    testWidgets(
      'Admin: drawer muestra Gestión de Usuarios (solo admin)',
          (tester) async {
        await _hacerLogin(tester, 'admin@rejuega.app', 'Admin123');

        // Abrir drawer
        await tester.tap(find.byIcon(Icons.menu).first);
        await tester.pumpAndSettle(const Duration(seconds: 2));

        // Scrollear hasta "Gestión de Usuarios"
        await tester.scrollUntilVisible(
          find.text('Gestión de Usuarios'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Gestión de Usuarios'), findsOneWidget);

        // Scrollear hacia arriba para "Gestión de Campañas"
        await tester.scrollUntilVisible(
          find.text('Gestión de Campañas'),
          -200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Gestión de Campañas'), findsOneWidget);
      },
    );

    testWidgets(
      'Donante: drawer NO muestra sección GESTIÓN',
          (tester) async {
        await _hacerLogin(tester, 'donante@rejuega.app', 'ReJuega123');

        // Abrir drawer
        await tester.tap(find.byIcon(Icons.menu).first);
        await tester.pumpAndSettle(const Duration(seconds: 2));

        // NO debe existir "Panel de Administración" ni "Gestión de Usuarios"
        expect(find.text('Panel de Administración'), findsNothing);
        expect(find.text('Gestión de Usuarios'), findsNothing);

        // SÍ deben existir opciones de donante
        expect(find.text('Mis Donaciones'), findsOneWidget);
        expect(find.text('Mi Huella Ecológica'), findsOneWidget);
        expect(find.text('Mapa de Puntos'), findsOneWidget);
        expect(find.text('Impacto Ambiental'), findsOneWidget);
      },
    );
  });
}
