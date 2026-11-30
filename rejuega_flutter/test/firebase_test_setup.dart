// (nuevo) Mockea el plugin firebase_core para que FirebaseFirestore.instance
// (nuevo) no lance en el test runner. Los tests de integración usan el camino
// (nuevo) Node (HTTP 200), así que nunca ejecutan queries reales de Firestore.
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_core_platform_interface/firebase_core_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void initializeFirebaseForTest() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel('plugins.flutter.io/firebase_core')
      .setMockMethodCallHandler((call) async {
    if (call.method == 'initializeApp') {
      return <String, dynamic>{
        'name': '[DEFAULT]',
        'options': <String, dynamic>{
          'apiKey': 'test-api-key',
          'appId': 'test-app-id',
          'messagingSenderId': 'test-sender-id',
          'projectId': 'test-project-id',
        },
      };
    }
    return null;
  });

  Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: 'test-api-key',
      appId: 'test-app-id',
      messagingSenderId: 'test-sender-id',
      projectId: 'test-project-id',
    ),
  );
}