// (modificado) Puntos fijos y eventos de recojo con CRUD completo y logging detallado de MySQL.
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import '../../core/utils/logger.dart';
import '../models/app_models.dart';
import '../services/http_client.dart';
import 'repo_utils.dart';

class PuntoRecojoRepository {
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  // ---------- PUNTOS FIJOS ----------
  Future<List<PuntoEntregaModel>> obtenerPuntosActivos() => nodeFirst(
        tag: 'PUNTOS',
        node: () async {
          final res = await HttpClient.instance.get('/api/delivery-points');
          final list = (res.data['data'] as List<dynamic>? ?? []);
          return list
              .map((e) => PuntoEntregaModel.fromFirestoreMap(Map<String, dynamic>.from(e as Map)))
              .where((p) => p.activo)
              .toList();
        },
        respaldo: () async {
          final snap = await _fs.collection('deliveryPoints')
              .where('activo', isEqualTo: true).get();
          return snap.docs.map(PuntoEntregaModel.fromFirestore).toList();
        },
      );

  Future<List<PuntoEntregaModel>> obtenerTodosPuntos() => nodeFirst(
        tag: 'PUNTOS_ALL',
        node: () async {
          final res = await HttpClient.instance.get('/api/delivery-points');
          final list = (res.data['data'] as List<dynamic>? ?? []);
          return list
              .map((e) => PuntoEntregaModel.fromFirestoreMap(Map<String, dynamic>.from(e as Map)))
              .toList();
        },
        respaldo: () async {
          final snap = await _fs.collection('deliveryPoints').get();
          return snap.docs.map(PuntoEntregaModel.fromFirestore).toList();
        },
      );

  Future<void> crearPunto(PuntoEntregaModel p) async {
    try {
      final resp = await HttpClient.instance.post('/api/delivery-points', data: {
        'id': p.id,
        'nombre': p.nombre,
        'direccion': p.direccion,
        'horario': p.horario.isEmpty ? null : p.horario,
        'dias_atencion': p.dias.isEmpty ? null : p.dias.join(','),
        'hora_inicio': p.horaInicio.isEmpty ? null : p.horaInicio,
        'hora_fin': p.horaFin.isEmpty ? null : p.horaFin,
        'latitud': p.latitud,
        'longitud': p.longitud,
        'activo': 1,
        'creado_por': p.creadoPor.isEmpty ? null : p.creadoPor,
      });
      AppLogger.i('>>> PUNTO CREATE MySQL OK: ${p.id} (HTTP ${resp.statusCode})');
    } on DioException catch (e) {
      AppLogger.e('>>> PUNTO CREATE MySQL FAIL → HTTP ${e.response?.statusCode} | body: ${e.response?.data}');
    } catch (e) {
      AppLogger.e('>>> PUNTO CREATE MySQL FAIL → $e');
    }
    await _fs.collection('deliveryPoints').doc(p.id).set(p.toFirestoreMap());
  }

  Future<void> actualizarPunto(PuntoEntregaModel p) async {
    try {
      final resp = await HttpClient.instance.put('/api/delivery-points/${p.id}', data: {
        'nombre': p.nombre,
        'direccion': p.direccion,
        'horario': p.horario.isEmpty ? null : p.horario,
        'dias_atencion': p.dias.isEmpty ? null : p.dias.join(','),
        'hora_inicio': p.horaInicio.isEmpty ? null : p.horaInicio,
        'hora_fin': p.horaFin.isEmpty ? null : p.horaFin,
        'latitud': p.latitud,
        'longitud': p.longitud,
        'activo': p.activo ? 1 : 0,
      });
      AppLogger.i('>>> PUNTO UPDATE MySQL OK: ${p.id} (HTTP ${resp.statusCode})');
    } on DioException catch (e) {
      AppLogger.e('>>> PUNTO UPDATE MySQL FAIL → HTTP ${e.response?.statusCode} | body: ${e.response?.data}');
    } catch (e) {
      AppLogger.e('>>> PUNTO UPDATE MySQL FAIL → $e');
    }
    await _fs.collection('deliveryPoints').doc(p.id).set(p.toFirestoreMap());
  }

  // (nuevo) Eliminar punto fijo.
  Future<void> eliminarPunto(String id) async {
    try {
      await HttpClient.instance.delete('/api/delivery-points/$id');
      AppLogger.i('>>> PUNTO DELETE OK MySQL: $id');
    } catch (e) {
      AppLogger.w('>>> PUNTO DELETE FAIL MySQL: $e');
    }
    try {
      await _fs.collection('deliveryPoints').doc(id).delete();
      AppLogger.i('>>> PUNTO DELETE OK Firestore: $id');
    } catch (e) {
      AppLogger.e('>>> PUNTO DELETE FAIL Firestore: $e');
    }
  }

  // ---------- EVENTOS ----------
  Future<List<PickupEventModel>> obtenerTodosEventos() => nodeFirst(
        tag: 'EVENTOS_ALL',
        node: () async {
          final res = await HttpClient.instance.get('/api/pickup-events');
          final list = (res.data['data'] as List<dynamic>? ?? []);
          return list
              .map((e) => PickupEventModel.fromFirestoreMap(Map<String, dynamic>.from(e as Map)))
              .toList();
        },
        respaldo: () async {
          final snap = await _fs.collection('pickupEvents').get();
          return snap.docs.map(PickupEventModel.fromFirestore).toList();
        },
      );

  Future<List<PickupEventModel>> obtenerEventosPorCampaign(String campaignId) => nodeFirst(
        tag: 'EVENTOS',
        node: () async {
          final res = await HttpClient.instance.get(
            '/api/pickup-events',
            queryParameters: {'campaign_id': campaignId},
          );
          final list = (res.data['data'] as List<dynamic>? ?? []);
          return list
              .map((e) => PickupEventModel.fromFirestoreMap(Map<String, dynamic>.from(e as Map)))
              .toList();
        },
        respaldo: () async {
          final snap = await _fs.collection('pickupEvents')
              .where('campaignId', isEqualTo: campaignId).get();
          return snap.docs.map(PickupEventModel.fromFirestore).toList();
        },
      );

  Future<void> crearEvento(PickupEventModel e) async {
    try {
      final resp = await HttpClient.instance.post('/api/pickup-events', data: {
        'id': e.id,
        'campaign_id': e.campaignId,
        'nombre': e.nombre,
        'lugar': e.lugar.isEmpty ? null : e.lugar,
        'direccion': e.direccion.isEmpty ? null : e.direccion,
        'fecha': e.fecha,
        'hora': e.hora.length == 5 ? '${e.hora}:00' : e.hora,
        'latitud': e.latitud,
        'longitud': e.longitud,
        'activo': 1,
        'creado_por': e.creadoPor.isEmpty ? null : e.creadoPor,
      });
      AppLogger.i('>>> EVENTO CREATE MySQL OK: ${e.id} (HTTP ${resp.statusCode})');
    } on DioException catch (err) {
      AppLogger.e('>>> EVENTO CREATE MySQL FAIL → HTTP ${err.response?.statusCode} | body: ${err.response?.data}');
    } catch (err) {
      AppLogger.e('>>> EVENTO CREATE MySQL FAIL → $err');
    }
    await _fs.collection('pickupEvents').doc(e.id).set(e.toFirestoreMap());
  }

  Future<void> actualizarEvento(PickupEventModel e) async {
    try {
      final resp = await HttpClient.instance.put('/api/pickup-events/${e.id}', data: {
        'campaign_id': e.campaignId,
        'nombre': e.nombre,
        'lugar': e.lugar.isEmpty ? null : e.lugar,
        'direccion': e.direccion.isEmpty ? null : e.direccion,
        'fecha': e.fecha,
        'hora': e.hora.length == 5 ? '${e.hora}:00' : e.hora,
        'latitud': e.latitud,
        'longitud': e.longitud,
        'activo': e.activo ? 1 : 0,
      });
      AppLogger.i('>>> EVENTO UPDATE MySQL OK: ${e.id} (HTTP ${resp.statusCode})');
    } on DioException catch (err) {
      AppLogger.e('>>> EVENTO UPDATE MySQL FAIL → HTTP ${err.response?.statusCode} | body: ${err.response?.data}');
    } catch (err) {
      AppLogger.e('>>> EVENTO UPDATE MySQL FAIL → $err');
    }
    await _fs.collection('pickupEvents').doc(e.id).set(e.toFirestoreMap());
  }

  // (nuevo) Eliminar evento de recojo.
  Future<void> eliminarEvento(String id) async {
    try {
      await HttpClient.instance.delete('/api/pickup-events/$id');
      AppLogger.i('>>> EVENTO DELETE OK MySQL: $id');
    } catch (e) {
      AppLogger.w('>>> EVENTO DELETE FAIL MySQL: $e');
    }
    try {
      await _fs.collection('pickupEvents').doc(id).delete();
      AppLogger.i('>>> EVENTO DELETE OK Firestore: $id');
    } catch (e) {
      AppLogger.e('>>> EVENTO DELETE FAIL Firestore: $e');
    }
  }
}
