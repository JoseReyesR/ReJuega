// (nuevo) Prueba de integración: CampaignRepository contra Node real.
// (nuevo) Valida que obtenga campañas activas y que el detalle funcione.
// (nuevo) REQUIERE: servidor Node corriendo.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/data/repository/campaign_repository.dart';
import '../firebase_test_setup.dart';   // (nuevo)
void main() {

  setUpAll(() => initializeFirebaseForTest());   // (nuevo)
  late CampaignRepository repo;

  setUp(() {
    repo = CampaignRepository();
  });

  test('obtenerCampaigns devuelve al menos 1 campaña', () async {
    final resultado = await repo.obtenerConOrigen();

    expect(resultado.data, isNotEmpty);
    expect(resultado.data.every((c) => c.titulo.isNotEmpty), true);
  });

  test('todas las campañas tienen estado válido', () async {
    final resultado = await repo.obtenerConOrigen();
    final estadosValidos = ['Activa', 'Cerrada'];

    for (final c in resultado.data) {
      expect(estadosValidos.contains(c.estado), true,
          reason: 'Estado inválido: ${c.estado}');
    }
  });

  test('obtenerPorId devuelve una campaña existente', () async {
    final resultado = await repo.obtenerConOrigen();
    if (resultado.data.isEmpty) return;  // Skip si no hay datos

    final primera = resultado.data.first;
    final detalle = await repo.obtenerPorId(primera.id);

    expect(detalle.id, primera.id);
    expect(detalle.titulo, primera.titulo);
  });
}