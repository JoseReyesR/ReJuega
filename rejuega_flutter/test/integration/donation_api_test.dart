// (nuevo) Pruebas de integración para el endpoint de donaciones.
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/data/remote/api/node_api.dart';
import 'package:rejuega_flutter/data/remote/model/node_dtos.dart';

void main() {
  late NodeApi api;
  late String testUserId;
  late String testCampaignId;

  setUp(() async {
    api = NodeApi();
    final users = await api.getUsers();
    testUserId = users.isNotEmpty ? users.first.uid : 'Ayt5Te7pZnd8PDf7nzO1b7kCBxx1';

    final campaigns = await api.getCampaigns();
    testCampaignId = campaigns.isNotEmpty ? campaigns.first.id : 'camp_001';
  });

  group('GET /api/donations', () {
    test('devuelve la lista de donaciones', () async {
      final donations = await api.getDonations();
      expect(donations, isNotNull);
      expect(donations, isList);
    });

    test('cada donación tiene uid y campaignFirestoreId', () async {
      final donations = await api.getDonations();
      for (final d in donations) {
        expect(d.uid, isNotEmpty);
        expect(d.campaignFirestoreId, isNotEmpty);
      }
    });

    test('filtra donaciones por campaign_id', () async {
      final donations = await api.getDonations(campaignId: testCampaignId);
      expect(donations, isList);
      for (final d in donations) {
        expect(d.campaignFirestoreId, testCampaignId);
      }
    });
  });

  group('POST, PUT y DELETE /api/donations', () {
    test('POST, PUT y DELETE /api/donations ciclo completo de una donación', () async {
      // (nuevo) Obtener IDs válidos
      final campaigns = await api.getCampaigns();
      final users = await api.getUsers();
      if (campaigns.isEmpty || users.isEmpty) return;

      final campaignId = campaigns.first.id;
      final userId = users.first.uid;

      // (nuevo) PASO 1: Crear donación (estado Pendiente por defecto)
      final testId = 'test-don-${DateTime.now().millisecondsSinceEpoch}';
      final nuevaDonacion = DonationNodeDto(
        id: testId,
        uid: userId,
        campaignFirestoreId: campaignId,
        nombre: 'Donación de Prueba',
        descripcion: 'Test de integración',
        condicion: 'Buen Estado',
        fotoUrl: 'https://example.com/test.jpg',
        estadoTrazabilidad: 'Pendiente',
        materialTipo: 'Plástico',
        co2AhorradoKg: 2.5,
        fechaRegistro: DateTime.now().millisecondsSinceEpoch,
        historial: [],
      );

      await api.createDonation(nuevaDonacion);

      // (nuevo) PASO 2: Verificar que se creó
      final creada = await api.getDonation(testId);
      expect(creada.nombre, 'Donación de Prueba');
      expect(creada.estadoTrazabilidad, 'Pendiente');

      // (nuevo) PASO 3: Actualizar SOLO el nombre (sin cambiar el estado)
      // (nuevo) Esto evita violar la restricción de DELETE (solo Pendiente)
      final actualizada = creada.copyWith(nombre: 'Donación Actualizada');
      await api.updateDonation(actualizada);

      // (nuevo) PASO 4: Verificar que el nombre cambió
      final verificada = await api.getDonation(testId);
      expect(verificada.nombre, 'Donación Actualizada');
      expect(verificada.estadoTrazabilidad, 'Pendiente'); // (nuevo) sigue en Pendiente

      // (nuevo) PASO 5: Eliminar (funciona porque sigue en estado Pendiente)
      await api.deleteDonation(testId);

      // (nuevo) PASO 6: Verificar que fue eliminada
      try {
        await api.getDonation(testId);
        fail('La donación no fue eliminada');
      } on DioException catch (e) {
        expect(e.response?.statusCode, 404);
      }
    });
  });
}
