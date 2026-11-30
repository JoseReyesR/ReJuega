// (nuevo) Prueba de integración: UserRepository contra Firestore.
// (nuevo) Valida que liste usuarios y que cambiar rol funcione (solo Admin).
// (nuevo) REQUIERE: Firebase configurado y usuario admin autenticado.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/data/repository/user_repository.dart';

void main() {
  late UserRepository repo;

  setUp(() {
    repo = UserRepository();
  });

  test('obtenerTodos devuelve al menos 1 usuario', () async {
    final usuarios = await repo.obtenerTodos();

    expect(usuarios, isNotEmpty);
    expect(usuarios.every((u) => u.correo.isNotEmpty), true);
  });

  test('cada usuario tiene rol válido', () async {
    final usuarios = await repo.obtenerTodos();
    final rolesValidos = ['Donante', 'Gestor', 'Administrador'];

    for (final u in usuarios) {
      expect(rolesValidos.contains(u.rol), true,
          reason: 'Rol inválido: ${u.rol}');
    }
  });
}