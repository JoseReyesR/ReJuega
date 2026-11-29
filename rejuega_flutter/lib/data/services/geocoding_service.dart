// (modificado) Geocoding con logs y sin límite estricto de país para que siempre devuelva resultados.
import 'dart:convert';
import 'package:dio/dio.dart';
import '../../core/utils/logger.dart';

class GeocodingService {
  GeocodingService._();

  static final Dio _dio = Dio(BaseOptions(
    headers: {
      'User-Agent': 'ReJuegaFlutter/1.0 (contacto: rejuega.app)',
    },
  ));

  static Future<List<GeoResult>> buscarDireccion(String query) async {
    if (query.trim().length < 3) return [];
    try {
      final url = 'https://nominatim.openstreetmap.org/search'
          '?q=${Uri.encodeComponent(query)}'
          '&format=jsonv2'
          '&limit=6'
          '&accept-language=es';
      AppLogger.d('>>> GEO: consultando $url');
      final resp = await _dio.get(url);
      AppLogger.d('>>> GEO: status ${resp.statusCode}');
      if (resp.statusCode != 200) return [];
      final List data = resp.data is String ? json.decode(resp.data) : (resp.data as List);
      AppLogger.d('>>> GEO: ${data.length} resultados');
      return data
          .map((e) => GeoResult(
                displayName: (e['display_name'] ?? '').toString(),
                latitud: double.tryParse(e['lat'].toString()) ?? 0,
                longitud: double.tryParse(e['lon'].toString()) ?? 0,
              ))
          .toList();
    } catch (e) {
      AppLogger.e('>>> GEO FAIL: $e');
      return [];
    }
  }

  static Future<String?> direccionDesdeCoordenadas(double lat, double lng) async {
    try {
      final url = 'https://nominatim.openstreetmap.org/reverse'
          '?lat=$lat&lon=$lng&format=jsonv2&accept-language=es';
      final resp = await _dio.get(url);
      if (resp.statusCode != 200) return null;
      final data = resp.data is String ? json.decode(resp.data) : (resp.data as Map);
      return data['display_name']?.toString();
    } catch (e) {
      return null;
    }
  }
}

class GeoResult {
  final String displayName;
  final double latitud;
  final double longitud;
  const GeoResult({required this.displayName, required this.latitud, required this.longitud});
}
