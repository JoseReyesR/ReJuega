// (nuevo) Servicio de notificaciones push con Firebase Cloud Messaging.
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
      await _guardarToken(uid, token);
    }

    // (nuevo) Escuchar cambios de token.
    _messaging.onTokenRefresh.listen((newToken) {
      _guardarToken(uid, newToken);
    });

    // (nuevo) Manejar mensajes en primer plano.
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      AppLogger.i('>>> FCM Foreground Message: ${message.notification?.title}');
    });
  }

  // (nuevo) Guarda el token en MySQL vía Node.
  Future<void> _guardarToken(String uid, String token) async {
    try {
      await HttpClient.instance.put('/api/users/$uid', data: {
        'fcm_token': token,
      });
      AppLogger.i('>>> FCM Token guardado en MySQL');
    } catch (e) {
      AppLogger.w('>>> FCM Token FAIL: $e');
    }
  }
}
