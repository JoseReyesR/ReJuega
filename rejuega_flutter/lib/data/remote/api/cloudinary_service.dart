// (nuevo) Subida de imágenes a Cloudinary (compatible con Web y Móvil).
import 'package:image_picker/image_picker.dart';
import 'package:dio/dio.dart';
import '../../../data/remote/api/api_config.dart';

class CloudinaryService {
  static Future<String> subirImagen(XFile file) async {
    final bytes = await file.readAsBytes();
    final formData = FormData.fromMap({
      'file': MultipartFile.fromBytes(bytes, filename: file.name),
      'upload_preset': ApiConfig.uploadPreset,
    });

    final resp = await Dio().post(
      'https://api.cloudinary.com/v1_1/${ApiConfig.cloudName}/image/upload',
      data: formData,
    );

    final url = resp.data['secure_url'];
    if (url == null) throw Exception('Cloudinary no devolvió URL');
    return url as String;
  }
}
