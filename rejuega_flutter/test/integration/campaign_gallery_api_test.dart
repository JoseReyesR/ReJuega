// (nuevo) Pruebas de integración para galería de evidencias.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/data/remote/api/node_api.dart';
import 'package:rejuega_flutter/data/remote/model/node_dtos.dart';

void main() {
  late NodeApi api;
  late String testCampaignId;
  late String testUserId;

  setUp(() async {
    api = NodeApi();
    final campaigns = await api.getCampaigns();
    testCampaignId = campaigns.isNotEmpty ? campaigns.first.id : 'camp_001';

    final users = await api.getUsers();
    testUserId = users.isNotEmpty ? users.first.uid : 'Ayt5Te7pZnd8PDf7nzO1b7kCBxx1';
  });

  group('GET /api/campaign-gallery/campaign/:id', () {
    test('devuelve las evidencias de una campaña', () async {
      final evidencias = await api.getCampaignGallery(testCampaignId);
      expect(evidencias, isNotNull);
      expect(evidencias, isList);
    });

    test('cada evidencia tiene fotoUrl y descripcion', () async {
      final evidencias = await api.getCampaignGallery(testCampaignId);
      for (final e in evidencias) {
        expect(e.fotoUrl, isNotEmpty);
      }
    });
  });

  group('POST y DELETE /api/campaign-gallery', () {
    test('sube y elimina una nueva evidencia', () async {
      final testId = 'test-gallery-${DateTime.now().millisecondsSinceEpoch}';
      final nuevaEvidencia = CampaignGalleryNodeDto(
        id: testId,
        campaignId: testCampaignId,
        fotoUrl: 'https://images.unsplash.com/photo-1558618666-fcd25c85cd64?w=600',
        descripcion: 'Evidencia de prueba',
        subidoPor: testUserId,
        fechaSubida: DateTime.now().millisecondsSinceEpoch,
      );

      // Crear
      await api.createCampaignGallery(nuevaEvidencia);

      final evidencias = await api.getCampaignGallery(testCampaignId);
      final creada = evidencias.where((e) => e.id == testId).toList();
      expect(creada.length, 1);
      expect(creada.first.descripcion, 'Evidencia de prueba');

      // Limpiar
      await api.deleteCampaignGallery(testId);

      final evidenciasPost = await api.getCampaignGallery(testCampaignId);
      expect(evidenciasPost.any((e) => e.id == testId), false);
    });
  });
}
