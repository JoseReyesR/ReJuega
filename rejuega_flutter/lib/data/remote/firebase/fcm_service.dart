// (modificado) Servicio de notificaciones push FCM con logging detallado y guardado de fcm_token.
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../../util/logger.dart';
import '../api/http_client.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  AppLogger.i('>>> FCM Background Message: ${message.notification?.title}');
}

class FcmService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  Future<void> inicializar(String uid) async {
    if (kIsWeb) {
      AppLogger.i('>>> FCM: Web no soporta FCM nativo en este entorno, omitiendo inicialización');
      return;
    }

    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true, badge: true, sound: true,
    );

    NotificationSettings settings = await _messaging.requestPermission(
      alert: true, announcement: false, badge: true, carPlay: false,
      criticalAlert: false, provisional: false, sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      AppLogger.i('>>> FCM: Permisos concedidos');
    }

    final token = await _messaging.getToken();
    if (token != null) {
      await _guardarToken(token);
    }

    _messaging.onTokenRefresh.listen((newToken) {
      _guardarToken(newToken);
    });

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      AppLogger.i('>>> FCM Foreground Message: ${message.notification?.title}');
    });
  }

  Future<void> _guardarToken(String token) async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        AppLogger.e('No hay usuario autenticado, no se puede guardar el token');
        return;
      }

      AppLogger.i('>>> FCM GUARDAR TOKEN para uid: $uid');
      AppLogger.i('>>> FCM TOKEN: ${token.length > 20 ? token.substring(0, 20) : token}...');

      final response = await HttpClient.instance.put(
        '/api/users/$uid',
        data: {'fcm_token': token},
      );

      AppLogger.i('>>> FCM TOKEN GUARDADO OK: ${response.statusCode}');
    } on DioException catch (e) {
      AppLogger.e('>>> FCM TOKEN ERROR → HTTP ${e.response?.statusCode} | body: ${e.response?.data}');
    } catch (e) {
      AppLogger.e('>>> FCM TOKEN ERROR: $e');
    }
  }
}
