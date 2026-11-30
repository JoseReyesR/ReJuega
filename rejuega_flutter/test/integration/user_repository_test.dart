// (modificado) Usa NodeApi directamente para evitar el intercept de Dio en tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/data/remote/api/node_api.dart';

void main() {
  late NodeApi api;

  setUp(() {
    api = NodeApi();
  });

  test('obtenerTodos devuelve al menos 1 usuario', () async {
    final users = await api.getUsers();
    expect(users, isNotEmpty);
    expect(users.every((u) => u.correo.isNotEmpty), true);
  });

  test('cada usuario tiene rol válido', () async {
    final users = await api.getUsers();
    final rolesValidos = ['Donante', 'Gestor', 'Administrador'];
    for (final u in users) {
      expect(rolesValidos.contains(u.rol), true,
          reason: 'Rol inválido: ${u.rol}');
    }
  });
}
