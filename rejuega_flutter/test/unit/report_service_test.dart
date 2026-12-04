// (nuevo) Pruebas unitarias de ReportService.
// (nuevo) Valida filtrado, conteo por estado, CO2 total y top donantes.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/util/report_service.dart';
import 'package:rejuega_flutter/model/app_models.dart';

void main() {
  // (nuevo) Datos de prueba reutilizables.
  final donaciones = [
    DonationModel(
      id: 'd1', uid: 'u1', campaignFirestoreId: 'c1',
      nombre: 'Oso', co2AhorradoKg: 2.5, materialTipo: 'Plástico',
      estadoTrazabilidad: 'Pendiente',
      fechaRegistro: DateTime(2026, 11, 15).millisecondsSinceEpoch,
      historial: [],
    ),
    DonationModel(
      id: 'd2', uid: 'u1', campaignFirestoreId: 'c1',
      nombre: 'Carro', co2AhorradoKg: 1.5, materialTipo: 'Madera',
      estadoTrazabilidad: 'Aprobado',
      fechaRegistro: DateTime(2026, 11, 20).millisecondsSinceEpoch,
      historial: [],
    ),
    DonationModel(
      id: 'd3', uid: 'u2', campaignFirestoreId: 'c2',
      nombre: 'Muñeca', co2AhorradoKg: 3.0, materialTipo: 'Plástico',
      estadoTrazabilidad: 'Rechazado',
      fechaRegistro: DateTime(2026, 10, 5).millisecondsSinceEpoch,
      historial: [],
    ),
    DonationModel(
      id: 'd4', uid: 'u2', campaignFirestoreId: 'c1',
      nombre: 'Pelota', co2AhorradoKg: 1.0, materialTipo: 'Metal',
      estadoTrazabilidad: 'Entregado',
      fechaRegistro: DateTime(2026, 11, 25).millisecondsSinceEpoch,
      historial: [],
    ),
  ];

  group('ReportService.filtrarDonaciones', () {
    test('filtra solo donaciones dentro del rango de fechas', () {
      final desde = DateTime(2026, 11, 1);
      final hasta = DateTime(2026, 11, 30);
      final resultado = ReportService.filtrarDonaciones(donaciones, desde, hasta, null);

      expect(resultado.length, 3);  // d1, d2, d4 (noviembre)
      expect(resultado.any((d) => d.id == 'd3'), false);  // d3 es octubre
    });

    test('filtra por campaña específica', () {
      final desde = DateTime(2026, 1, 1);
      final hasta = DateTime(2026, 12, 31);
      final resultado = ReportService.filtrarDonaciones(donaciones, desde, hasta, 'c1');

      expect(resultado.length, 3);  // d1, d2, d4 (campaña c1)
      expect(resultado.every((d) => d.campaignFirestoreId == 'c1'), true);
    });

    test('retorna lista vacía si no hay donaciones en el rango', () {
      final desde = DateTime(2026, 1, 1);
      final hasta = DateTime(2026, 1, 31);
      final resultado = ReportService.filtrarDonaciones(donaciones, desde, hasta, null);
      expect(resultado.length, 0);
    });

    test('filtra por campaña Y fechas combinadas', () {
      final desde = DateTime(2026, 11, 1);
      final hasta = DateTime(2026, 11, 30);
      final resultado = ReportService.filtrarDonaciones(donaciones, desde, hasta, 'c2');
      expect(resultado.length, 0);  // c2 solo tiene d3 en octubre
    });
  });

  group('ReportService.porEstado', () {
    test('cuenta correctamente los estados', () {
      final desde = DateTime(2026, 1, 1);
      final hasta = DateTime(2026, 12, 31);
      final filtradas = ReportService.filtrarDonaciones(donaciones, desde, hasta, null);
      final conteo = ReportService.porEstado(filtradas);

      expect(conteo['Pendiente'], 1);
      expect(conteo['Aprobado'], 1);
      expect(conteo['Rechazado'], 1);
      expect(conteo['Entregado'], 1);
      expect(conteo['En Revision'], 0);
    });
  });

  group('ReportService.co2Total', () {
    test('suma correctamente el CO2 de todas las donaciones', () {
      final total = ReportService.co2Total(donaciones);
      expect(total, 8.0);  // 2.5 + 1.5 + 3.0 + 1.0
    });

    test('retorna 0 para lista vacía', () {
      expect(ReportService.co2Total([]), 0.0);
    });
  });

  group('ReportService.validas', () {
    test('solo incluye Aprobado y Entregado', () {
      final validas = ReportService.validas(donaciones);
      expect(validas.length, 2);
      expect(validas.every((d) =>
      d.estadoTrazabilidad == 'Aprobado' ||
          d.estadoTrazabilidad == 'Entregado'), true);
    });

    test('CO2 de válidas es correcto', () {
      final validas = ReportService.validas(donaciones);
      expect(ReportService.co2Total(validas), 2.5);  // 1.5 + 1.0
    });
  });

  group('ReportService.porMaterial', () {
    test('agrupa CO2 por tipo de material', () {
      final porMat = ReportService.porMaterial(donaciones);
      expect(porMat['Plástico'], 5.5);  // 2.5 + 3.0
      expect(porMat['Madera'], 1.5);
      expect(porMat['Metal'], 1.0);
    });
  });

  group('ReportService.topDonantes', () {
    test('retorna top N donantes ordenados por cantidad', () {
      final desde = DateTime(2026, 1, 1);
      final hasta = DateTime(2026, 12, 31);
      final filtradas = ReportService.filtrarDonaciones(donaciones, desde, hasta, null);
      final top = ReportService.topDonantes(filtradas, [], 2);

      expect(top.length, 2);
      // Ambos tienen 2 donaciones, el orden depende de la implementación
      expect((top[0][1] as int) >= (top[1][1] as int), true);
    });
  });
}
