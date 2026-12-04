// (nuevo) Pruebas de integración para notificaciones.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/data/remote/api/node_api.dart';
import 'package:rejuega_flutter/data/remote/model/node_dtos.dart';

void main() {
  late NodeApi api;
  late String testUserId;

  setUp(() async {
    api = NodeApi();
    final users = await api.getUsers();
    testUserId = users.isNotEmpty ? users.first.uid : 'Ayt5Te7pZnd8PDf7nzO1b7kCBxx1';
  });

  group('GET /api/notifications/user/:uid', () {
    test('devuelve las notificaciones de un usuario', () async {
      final notifications = await api.getNotifications(testUserId);
      expect(notifications, isNotNull);
      expect(notifications, isList);
    });

    test('cada notificación tiene titulo y mensaje', () async {
      final notifications = await api.getNotifications(testUserId);
      for (final n in notifications) {
        expect(n.titulo, isNotEmpty);
        expect(n.mensaje, isNotEmpty);
      }
    });
  });

  group('GET /api/notifications/user/:uid/unread-count', () {
    test('devuelve el conteo de no leídas', () async {
      final count = await api.getUnreadNotificationCount(testUserId);
      expect(count, isA<int>());
      expect(count, greaterThanOrEqualTo(0));
    });
  });

  group('POST, PUT y DELETE /api/notifications', () {
    test('crea, marca como leída y elimina una notificación', () async {
      final testId = 'test-notif-${DateTime.now().millisecondsSinceEpoch}';
      final nuevaNotif = NotificationNodeDto(
        id: testId,
        uidDestinatario: testUserId,
        titulo: 'Notificación de Prueba',
        mensaje: 'Este es un mensaje de prueba',
        tipo: 'general',
        leido: false,
        fechaCreacion: DateTime.now().millisecondsSinceEpoch,
      );

      // Crear
      await api.createNotification(nuevaNotif);

      final notifs = await api.getNotifications(testUserId);
      final creada = notifs.where((n) => n.id == testId).toList();
      expect(creada.length, 1);
      expect(creada.first.titulo, 'Notificación de Prueba');

      // Marcar como leída
      await api.markNotificationAsRead(testId);

      // Limpiar
      await api.deleteNotification(testId);
    });
  });
}
