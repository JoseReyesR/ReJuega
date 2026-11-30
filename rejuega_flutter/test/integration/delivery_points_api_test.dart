// (nuevo) Pruebas de integración para puntos de recojo.
// (nuevo) Valida: listar, crear, actualizar, eliminar.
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

  group('GET /api/delivery-points', () {
    test('devuelve la lista de puntos de recojo', () async {
      final points = await api.getDeliveryPoints();
      expect(points, isNotNull);
      expect(points, isList);
    });

    test('cada punto tiene nombre y dirección', () async {
      final points = await api.getDeliveryPoints();
      for (final p in points) {
        expect(p.nombre, isNotEmpty);
        expect(p.direccion, isNotEmpty);
      }
    });
  });

  group('POST, PUT y DELETE /api/delivery-points', () {
    test('ciclo completo de un punto de recojo', () async {
      final testId = 'test-point-${DateTime.now().millisecondsSinceEpoch}';
      final nuevoPunto = PuntoEntregaNodeDto(
        id: testId,
        nombre: 'Punto de Prueba',
        direccion: 'Av. Test 123',
        horario: 'Lun-Vie 8-18',
        diasAtencion: 'Lun,Mar,Mie,Jue,Vie',
        horaInicio: '08:00',
        horaFin: '18:00',
        latitud: -8.1116,
        longitud: -79.0288,
        activo: 1,
        creadoPor: testUserId,
      );

      // Crear
      await api.createDeliveryPoint(nuevoPunto);

      final points = await api.getDeliveryPoints();
      final creado = points.where((p) => p.id == testId).toList();
      expect(creado.length, 1);
      expect(creado.first.nombre, 'Punto de Prueba');

      // Actualizar
      final actualizado = creado.first.copyWith(nombre: 'Punto Actualizado');
      await api.updateDeliveryPoint(actualizado);

      final pointsModificados = await api.getDeliveryPoints();
      final encontrado = pointsModificados.firstWhere((p) => p.id == testId);
      expect(encontrado.nombre, 'Punto Actualizado');

      // Eliminar
      await api.deleteDeliveryPoint(testId);

      final pointsRestantes = await api.getDeliveryPoints();
      expect(pointsRestantes.any((p) => p.id == testId), false);
    });
  });
}
