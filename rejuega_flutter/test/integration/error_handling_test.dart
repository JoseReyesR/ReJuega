// (nuevo) Pruebas de integración para manejo de errores.
// (nuevo) Valida que el servidor responda correctamente a errores 400, 404.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/data/remote/api/node_api.dart';
import 'package:rejuega_flutter/data/remote/model/node_dtos.dart';
import 'package:dio/dio.dart';

void main() {
  late NodeApi api;

  setUp(() {
    api = NodeApi();
  });

  group('Errores 404 - Recursos no encontrados', () {
    test('GET /api/campaigns/:id con ID inexistente retorna 404', () async {
      try {
        await api.getCampaign('id-que-no-existe');
        fail('Debería haber lanzado excepción 404');
      } on DioException catch (e) {
        expect(e.response?.statusCode, 404);
      }
    });

    test('GET /api/donations/:id con ID inexistente retorna 404', () async {
      try {
        await api.getDonation('id-que-no-existe');
        fail('Debería haber lanzado excepción 404');
      } on DioException catch (e) {
        expect(e.response?.statusCode, 404);
      }
    });

    test('GET /api/materiales/:id con ID inexistente retorna 404', () async {
      try {
        await api.getMaterial('999');
        fail('Debería haber lanzado excepción 404');
      } on DioException catch (e) {
        expect(e.response?.statusCode, 404);
      }
    });
  });

  group('Errores 400 - Bad Request', () {
    test('POST /api/campaigns sin campos requeridos retorna 400', () async {
      try {
        await api.createCampaign(CampaignNodeDto(
          id: '', titulo: '', descripcion: '',
          fechaInicio: '', fechaFin: '', estado: '',
          imagenUrl: '', creadoPor: '', fechaCreacion: 0,
        ));
        fail('Debería haber lanzado excepción 400');
      } on DioException catch (e) {
        expect(e.response?.statusCode, 400);
      }
    });

    test('POST /api/donations sin campos requeridos retorna 400', () async {
      try {
        await api.createDonation(DonationNodeDto(
          id: '', uid: '', campaignFirestoreId: '',
          nombre: '', descripcion: '', condicion: '',
          fotoUrl: '', estadoTrazabilidad: '',
          materialTipo: '', co2AhorradoKg: 0,
          fechaRegistro: 0, historial: [],
        ));
        fail('Debería haber lanzado excepción 400');
      } on DioException catch (e) {
        expect(e.response?.statusCode, 400);
      }
    });
  });
}
