// (nuevo) Servicio de geocoding usando Nominatim (OpenStreetMap).
// (nuevo) Equivalente al GeocodingRepository de Kotlin pero con Nominatim.
import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/utils/logger.dart';

class GeocodingService {
  GeocodingService._();

  static final Dio _dio = Dio(BaseOptions(
    headers: {
      'User-Agent': 'ReJuega/1.0 (pe.rejuega.app)',
    },
  ));

  // (nuevo) Busca direcciones por texto. Retorna lista de resultados con coordenadas.
  static Future<List<GeoResult>> buscarDireccion(String query) async {
    if (query.trim().isEmpty) return [];

    try {
      final url = 'https://nominatim.openstreetmap.org/search?'
          'q=${Uri.encodeComponent(query)}'
          '&format=json'
          '&limit=5'
          '&countrycodes=pe'
          '&accept-language=es';

      final resp = await _dio.get(url);

      if (resp.statusCode != 200) return [];

      final List data = resp.data is String ? json.decode(resp.data) : (resp.data as List);
      return data
          .map((e) => GeoResult(
                displayName: e['display_name'] ?? '',
                latitud: double.parse(e['lat'].toString()),
                longitud: double.parse(e['lon'].toString()),
              ))
          .toList();
    } catch (e) {
      AppLogger.w('>>> GEOCODING FAIL: $e');
      return [];
    }
  }

  // (nuevo) Geocoding inverso: de coordenadas a dirección.
  static Future<String?> direccionDesdeCoordenadas(
      double lat, double lng) async {
    try {
      final url = 'https://nominatim.openstreetmap.org/reverse?'
          'lat=$lat&lon=$lng&format=json&accept-language=es';

      final resp = await _dio.get(url);

      if (resp.statusCode != 200) return null;

      final data = resp.data is String ? json.decode(resp.data) : (resp.data as Map);
      return data['display_name']?.toString();
    } catch (e) {
      return null;
    }
  }
}

// (nuevo) Resultado de búsqueda de dirección.
class GeoResult {
  final String displayName;
  final double latitud;
  final double longitud;

  const GeoResult({
    required this.displayName,
    required this.latitud,
    required this.longitud,
  });
}
