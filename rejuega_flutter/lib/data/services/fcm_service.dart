// (modificado) Servicio de notificaciones push FCM con logging detallado y guardado de fcm_token.
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../../core/utils/logger.dart';
import '../services/http_client.dart';

// (nuevo) Handler para mensajes en segundo plano (debe ser top-level).
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  AppLogger.i('>>> FCM Background Message: ${message.notification?.title}');
}

class FcmService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  // (nuevo) Inicializa FCM, pide permisos y guarda el token.
  Future<void> inicializar(String uid) async {
    // (nuevo) Manejador de mensajes en segundo plano.
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

    // (nuevo) Configuración para Android (canal de notificaciones).
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true, badge: true, sound: true,
    );

    // (nuevo) Pedir permisos en iOS (en Android es automático desde la API 33).
    NotificationSettings settings = await _messaging.requestPermission(
      alert: true, announcement: false, badge: true, carPlay: false,
      criticalAlert: false, provisional: false, sound: true,
    );

    if (settings.authorizationStatus == AuthorizationStatus.authorized) {
      AppLogger.i('>>> FCM: Permisos concedidos');
    }

    // (nuevo) Obtener y guardar el token en MySQL.
    final token = await _messaging.getToken();
    if (token != null) {
      await _guardarToken(token);
    }

    // (nuevo) Escuchar cambios de token.
    _messaging.onTokenRefresh.listen((newToken) {
      _guardarToken(newToken);
    });

    // (nuevo) Manejar mensajes en primer plano.
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      AppLogger.i('>>> FCM Foreground Message: ${message.notification?.title}');
    });
  }

  // (nuevo) Guarda el token en MySQL vía Node.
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
