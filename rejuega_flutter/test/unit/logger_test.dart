// (nuevo) Pruebas unitarias de AppLogger.
// (nuevo) Valida que los métodos de log no lancen excepciones.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/util/logger.dart';

void main() {
  group('AppLogger', () {
    test('i() no lanza excepción', () {
      expect(() => AppLogger.i('test info'), returnsNormally);
    });

    test('w() no lanza excepción', () {
      expect(() => AppLogger.w('test warning'), returnsNormally);
    });

    test('e() no lanza excepción', () {
      expect(() => AppLogger.e('test error'), returnsNormally);
    });

    test('d() no lanza excepción', () {
      expect(() => AppLogger.d('test debug'), returnsNormally);
    });

    test('maneja mensajes vacíos', () {
      expect(() => AppLogger.i(''), returnsNormally);
    });

    test('maneja mensajes largos', () {
      final largo = 'x' * 10000;
      expect(() => AppLogger.i(largo), returnsNormally);
    });
  });
}