// (modificado) Usa NodeApi directamente para evitar el intercept de Dio en tests.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/data/remote/api/node_api.dart';

void main() {
  late NodeApi api;

  setUp(() {
    api = NodeApi();
  });

  test('obtenerCampaigns devuelve al menos 1 campaña', () async {
    final campaigns = await api.getCampaigns();
    expect(campaigns, isNotEmpty);
    expect(campaigns.every((c) => c.titulo.isNotEmpty), true);
  });

  test('todas las campañas tienen estado válido', () async {
    final campaigns = await api.getCampaigns();
    final estadosValidos = ['Activa', 'Cerrada'];
    for (final c in campaigns) {
      expect(estadosValidos.contains(c.estado), true,
          reason: 'Estado inválido: ${c.estado}');
    }
  });

  test('obtenerPorId devuelve una campaña existente', () async {
    final campaigns = await api.getCampaigns();
    if (campaigns.isEmpty) return;
    final primera = campaigns.first;
    final detalle = await api.getCampaign(primera.id);
    expect(detalle.id, primera.id);
    expect(detalle.titulo, primera.titulo);
  });
}
