// (modificado) Abre el drawer y scrollea para que el ListView lazy construya los items.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/view/widgets/app_drawer.dart';
import 'package:rejuega_flutter/viewmodel/auth_providers.dart';
import 'package:rejuega_flutter/model/user_model.dart';

void main() {
  // (nuevo) Helper: monta el drawer dentro de un Scaffold y lo abre.
  Future<void> _abrirDrawer(WidgetTester tester, UserModel usuario) async {
    final scaffoldKey = GlobalKey<ScaffoldState>();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // (modificado) currentUserProvider es StreamProvider → usar Stream.value
          currentUserProvider.overrideWith((ref) => Stream.value(usuario)),
        ],
        child: MaterialApp(
          home: Scaffold(
            key: scaffoldKey,
            appBar: AppBar(title: const Text('Test')),
            drawer: const AppDrawer(),
            body: const SizedBox.shrink(),
          ),
        ),
      ),
    );
    // (nuevo) Abrir el drawer
    scaffoldKey.currentState!.openDrawer();
    await tester.pumpAndSettle();
  }

  group('AppDrawer por rol', () {
    testWidgets('Donante NO ve sección GESTIÓN', (WidgetTester tester) async {
      await _abrirDrawer(tester, UserModel(
        uid: 'u1', nombre: 'Donante Test', correo: 'donante@rejuega.app', rol: 'Donante',
      ));

      expect(find.text('Gestión de Campañas'), findsNothing);
      expect(find.text('Panel de Administración'), findsNothing);
      expect(find.text('Mis Donaciones'), findsOneWidget);
      expect(find.text('Mi Huella Ecológica'), findsOneWidget);
    });

    testWidgets('Gestor ve GESTIÓN pero NO Gestión de Usuarios', (WidgetTester tester) async {
      await _abrirDrawer(tester, UserModel(
        uid: 'u2', nombre: 'Gestor Test', correo: 'gestor@rejuega.app', rol: 'Gestor',
      ));

      // (nuevo) Scrollear hasta el item de gestión para que el ListView lo construya
      await tester.scrollUntilVisible(
        find.text('Panel de Administración'), 200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Panel de Administración'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Gestión de Campañas'), 200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Gestión de Campañas'), findsOneWidget);

      expect(find.text('Gestión de Usuarios'), findsNothing);
      expect(find.text('Mis Donaciones'), findsNothing);
    });

    testWidgets('Administrador ve TODO incluyendo Gestión de Usuarios', (WidgetTester tester) async {
      await _abrirDrawer(tester, UserModel(
        uid: 'u3', nombre: 'Admin Test', correo: 'admin@rejuega.app', rol: 'Administrador',
      ));

      await tester.scrollUntilVisible(
        find.text('Panel de Administración'), 200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Panel de Administración'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Gestión de Usuarios'), 200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Gestión de Usuarios'), findsOneWidget);
    });

    testWidgets('Todos los roles ven Notificaciones y Mi Perfil', (WidgetTester tester) async {
      await _abrirDrawer(tester, UserModel(
        uid: 'u1', nombre: 'Test', correo: 'test@rejuega.app', rol: 'Donante',
      ));

      await tester.scrollUntilVisible(
        find.text('Mi Perfil'), 200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('Notificaciones'), findsOneWidget);
      expect(find.text('Mi Perfil'), findsOneWidget);
      expect(find.text('Cerrar Sesión'), findsOneWidget);
    });
  });
}