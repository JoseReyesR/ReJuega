// (modificado) Usa NodeApi directamente para evitar el intercept de Dio en tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/data/remote/api/node_api.dart';

void main() {
  late NodeApi api;

  setUp(() {
    api = NodeApi();
  });

  test('obtenerMateriales devuelve los 7 materiales desde Node', () async {
    final materiales = await api.getMateriales();
    expect(materiales.length, 7);
    expect(materiales.every((m) => m.tipoMaterial.isNotEmpty), true);
    expect(materiales.every((m) => m.co2AhorradoKg > 0), true);
  });

  test('cada material tiene nombre y CO2 válido', () async {
    final materiales = await api.getMateriales();
    for (final m in materiales) {
      expect(m.tipoMaterial, isNotEmpty);
      expect(m.co2AhorradoKg, greaterThan(0));
    }
  });
}
