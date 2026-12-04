import 'package:flutter/foundation.dart';

// (modificado) URL del servidor inyectable en tiempo de compilación/ejecución.
// Desarrollo:  flutter run                          → usa la IP local (defaultValue)
// Nube:        flutter run --dart-define=NODE_URL=https://rejuega.onrender.com/
class ApiConfig {
  ApiConfig._();

  // (nuevo) Lee NODE_URL del entorno de build; si no se pasa, usa el default local.
  static const String _urlDefinida = String.fromEnvironment(
    'NODE_URL',
    defaultValue: 'http://192.168.100.106:3000/', // ← tu IP local de siempre
  );

  static String get nodeBaseUrl => kIsWeb ? 'http://localhost:3000/' : _urlDefinida;

  // (modificado) Timeouts ampliados: el plan free de Render puede tardar
  // 30–60 s en despertar del reposo (cold start) en la primera petición.
  static const int connectTimeoutSeconds = 30;
  static const int receiveTimeoutSeconds = 45;
  static const int sendTimeoutSeconds = 30;

  static const String cloudName = 'eg8sugwt';
  static const String uploadPreset = 'rejuega_preset';
}
