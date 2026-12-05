// (nuevo) Pruebas unitarias de parse_utils (conversión de fechas y números).
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/data/remote/model/parse_utils.dart';

void main() {
  group('parseMillis', () {
    test('convierte string de fecha a milisegundos', () {
      final resultado = parseMillis('2026-11-30 15:42:00');
      expect(resultado, isNotNull);
      expect(resultado, greaterThan(0));
    });

    test('retorna null para string vacío', () {
      expect(parseMillis(''), isNull);
    });

    test('retorna null para string inválido', () {
      expect(parseMillis('no-es-fecha'), isNull);
    });

    test('retorna null para null', () {
      expect(parseMillis(null), isNull);
    });

    test('convierte número directamente', () {
      final millis = DateTime(2026, 11, 30).millisecondsSinceEpoch;
      expect(parseMillis(millis), millis);
    });
  });

  group('parseInt', () {
    test('convierte string a entero', () {
      expect(parseInt('42'), 42);
    });

    // (modificado) retorna 0, no null, en string inválido
    test('retorna 0 para string inválido', () {
      expect(parseInt('abc'), 0);
    });

    // (modificado) retorna 0, no null, para null
    test('retorna 0 para null', () {
      expect(parseInt(null), 0);
    });

    test('retorna el número si ya es int', () {
      expect(parseInt(7), 7);
    });
  });

  group('parseDouble', () {
    test('convierte string a double', () {
      expect(parseDouble('3.14'), closeTo(3.14, 0.001));
    });

    // (modificado) retorna 0.0, no null, en string inválido
    test('retorna 0.0 para string inválido', () {
      expect(parseDouble('xyz'), 0.0);
    });

    // (modificado) retorna 0.0, no null, para null
    test('retorna 0.0 para null', () {
      expect(parseDouble(null), 0.0);
    });
  });
}