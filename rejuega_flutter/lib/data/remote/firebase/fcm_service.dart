// (modificado) Servicio de notificaciones push FCM con logging detallado y guardado de fcm_token.
// (modificado) Protección contra inicialización duplicada para pruebas E2E.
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
  bool _isInitializing = false; // (nuevo) Flag para evitar inicialización duplicada

  Future<void> inicializar(String uid) async {
    if (kIsWeb) {
      AppLogger.i('>>> FCM: Web no soporta FCM nativo en este entorno, omitiendo inicialización');
      return;
    }

    // (nuevo) Si ya está inicializando, no hacer nada
    if (_isInitializing) {
      AppLogger.i('>>> FCM: Ya está inicializando, omitiendo llamada duplicada');
      return;
    }

    _isInitializing = true;

    try {
      FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

      await _messaging.setForegroundNotificationPresentationOptions(
        alert: true, badge: true, sound: true,
      );

      // (nuevo) Try-catch alrededor de requestPermission para manejar el error gracefulmente
      NotificationSettings? settings;
      try {
        settings = await _messaging.requestPermission(
          alert: true, announcement: false, badge: true, carPlay: false,
          criticalAlert: false, provisional: false, sound: true,
        );
      } catch (e) {
        // (nuevo) Si falla porque ya hay una solicitud en progreso, esperar un poco y reintentar
        if (e.toString().contains('request for permissions is already running')) {
          AppLogger.i('>>> FCM: Solicitud de permisos ya en progreso, esperando...');
          await Future.delayed(const Duration(seconds: 2));
          try {
            settings = await _messaging.requestPermission(
              alert: true, announcement: false, badge: true, carPlay: false,
              criticalAlert: false, provisional: false, sound: true,
            );
          } catch (e2) {
            AppLogger.e('>>> FCM: Error al reintentar permisos: $e2');
          }
        } else {
          AppLogger.e('>>> FCM: Error al solicitar permisos: $e');
        }
      }

      if (settings?.authorizationStatus == AuthorizationStatus.authorized) {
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
    } catch (e) {
      AppLogger.e('>>> FCM: Error en inicialización: $e');
    } finally {
      // (nuevo) Liberar el flag después de 3 segundos para permitir reintentos
      Future.delayed(const Duration(seconds: 3), () {
        _isInitializing = false;
      });
    }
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