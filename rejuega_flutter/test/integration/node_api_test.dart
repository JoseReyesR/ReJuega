// (nuevo) Pruebas de integración directas contra NodeApi.
// (nuevo) Valida que el servidor Node responda correctamente a los endpoints clave.
// (nuevo) REQUIERE: servidor Node corriendo (npm run dev).
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/data/remote/api/node_api.dart';

void main() {
  late NodeApi api;

  setUp(() {
    api = NodeApi();
  });

  group('GET /api/materiales', () {
    test('devuelve los 7 materiales', () async {
      final materiales = await api.getMateriales();
      expect(materiales.length, 7);
      expect(materiales.every((m) => m.tipoMaterial.isNotEmpty), true);
      expect(materiales.every((m) => m.co2AhorradoKg > 0), true);
    });
  });

  group('GET /api/campaigns', () {
    test('devuelve al menos 1 campaña', () async {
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
  });

  group('GET /api/campaigns/:id', () {
    test('obtiene el detalle de una campaña existente', () async {
      final campaigns = await api.getCampaigns();
      if (campaigns.isEmpty) return;

      final primera = campaigns.first;
      final detalle = await api.getCampaign(primera.id);

      expect(detalle.id, primera.id);
      expect(detalle.titulo, primera.titulo);
    });
  });

  group('GET /api/users', () {
    test('devuelve al menos 1 usuario', () async {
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
  });

  group('GET /api/delivery-points', () {
    test('devuelve la lista de puntos de recojo', () async {
      final response = await api.getDeliveryPoints();
      // (nuevo) La respuesta puede estar vacía si no hay puntos, pero no debe fallar
      expect(response, isNotNull);
    });
  });

  group('GET /api/pickup-events', () {
    test('devuelve la lista de eventos', () async {
      final response = await api.getPickupEvents();
      expect(response, isNotNull);
    });
  });
}