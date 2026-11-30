// (nuevo) Prueba de integración: MaterialRepository contra Node real.
// (nuevo) Valida que obtenga los 7 materiales con CO2 > 0.
// (nuevo) REQUIERE: servidor Node corriendo en la IP configurada.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/data/repository/material_repository.dart';
import '../firebase_test_setup.dart';   // (nuevo)
void main() {
  setUpAll(() => initializeFirebaseForTest());   // (nuevo)
  late MaterialRepository repo;

  setUp(() {
    repo = MaterialRepository();
  });

  test('obtenerMateriales devuelve los 7 materiales desde Node', () async {
    final materiales = await repo.obtenerMateriales();

    expect(materiales.length, 7);
    expect(materiales.every((m) => m.tipoMaterial.isNotEmpty), true);
    expect(materiales.every((m) => m.co2AhorradoKg > 0), true);
  });

  test('cada material tiene nombre y CO2 válido', () async {
    final materiales = await repo.obtenerMateriales();

    for (final m in materiales) {
      expect(m.tipoMaterial, isNotEmpty);
      expect(m.co2AhorradoKg, greaterThan(0));
    }
  });
}