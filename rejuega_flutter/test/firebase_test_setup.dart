// (modificado) Ya no mockeamos Firebase. Las pruebas de integración
// (modificado) prueban NodeApi directamente, sin tocar Firestore.
// (modificado) Esto evita el problema con Pigeon en firebase_core v3+.
import 'package:flutter_test/flutter_test.dart';

void initializeFirebaseForTest() {
  // (nuevo) Solo aseguramos el binding. No inicializamos Firebase.
  TestWidgetsFlutterBinding.ensureInitialized();
}