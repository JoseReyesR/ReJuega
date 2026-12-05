// (nuevo) Pruebas unitarias de AppDateUtils.
// (nuevo) Valida formateo de fechas y horas sin dependencias externas.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/util/date_utils.dart';

void main() {
  group('AppDateUtils', () {
    test('fechaVisible formatea correctamente', () {
      final fecha = DateTime(2026, 11, 30);
      final resultado = AppDateUtils.fechaVisible(fecha);
      expect(resultado, '30/11/2026');
    });

    test('fechaHora formatea fecha y hora', () {
      final fecha = DateTime(2026, 11, 30, 15, 42);
      final resultado = AppDateUtils.fechaHora(fecha);
      expect(resultado, contains('30/11/2026'));
      expect(resultado, contains('15:42'));
    });

    test('dateToIso convierte a formato YYYY-MM-DD', () {
      final fecha = DateTime(2026, 5, 8);
      final resultado = AppDateUtils.dateToIso(fecha);
      expect(resultado, '2026-05-08');
    });

    test('fechaVisible con día y mes de un dígito agrega ceros', () {
      final fecha = DateTime(2026, 1, 5);
      final resultado = AppDateUtils.fechaVisible(fecha);
      expect(resultado, '05/01/2026');
    });
  });
}