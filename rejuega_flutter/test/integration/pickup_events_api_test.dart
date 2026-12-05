// (nuevo) Pruebas de integración para eventos de recojo.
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

  group('GET /api/pickup-events', () {
    test('devuelve la lista de eventos', () async {
      final events = await api.getPickupEvents();
      expect(events, isNotNull);
      expect(events, isList);
    });

    test('filtra eventos por campaign_id', () async {
      final events = await api.getPickupEvents(campaignId: testCampaignId);
      expect(events, isList);
      for (final e in events) {
        expect(e.campaignId, testCampaignId);
      }
    });
  });

  group('POST, PUT y DELETE /api/pickup-events', () {
    test('ciclo completo de un evento de recojo', () async {
      final testId = 'test-event-${DateTime.now().millisecondsSinceEpoch}';
      final nuevoEvento = PickupEventNodeDto(
        id: testId,
        campaignId: testCampaignId,
        nombre: 'Evento de Prueba',
        lugar: 'Plaza Principal',
        direccion: 'Av. España 123',
        fecha: '2026-12-15',
        hora: '10:00:00',
        latitud: -8.1116,
        longitud: -79.0288,
        activo: 1,
        creadoPor: testUserId,
      );

      // Crear
      await api.createPickupEvent(nuevoEvento);

      final events = await api.getPickupEvents();
      final creado = events.where((e) => e.id == testId).toList();
      expect(creado.length, 1);
      expect(creado.first.nombre, 'Evento de Prueba');

      // Actualizar
      final actualizado = creado.first.copyWith(nombre: 'Evento Actualizado');
      await api.updatePickupEvent(actualizado);

      final eventsActualizados = await api.getPickupEvents();
      final encontrado = eventsActualizados.firstWhere((e) => e.id == testId);
      expect(encontrado.nombre, 'Evento Actualizado');

      // Eliminar
      await api.deletePickupEvent(testId);

      final eventsRestantes = await api.getPickupEvents();
      expect(eventsRestantes.any((e) => e.id == testId), false);
    });
  });
}
