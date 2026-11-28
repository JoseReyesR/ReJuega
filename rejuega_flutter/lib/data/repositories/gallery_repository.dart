// (nuevo) Galería de evidencias con CRUD completo.
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../core/utils/logger.dart';
import '../models/app_models.dart';
import '../services/http_client.dart';
import '../services/node_api.dart';
import 'repo_utils.dart';

class GalleryRepository {
  final NodeApi _api = NodeApi();
  final FirebaseFirestore _fs = FirebaseFirestore.instance;

  Future<List<EvidenciaModel>> obtenerPorCampaign(String campaignId) => nodeFirst(
        tag: 'GALLERY',
        node: () async =>
            (await _api.getGallery(campaignId)).map(EvidenciaModel.fromDto).toList(),
        respaldo: () async {
          final snap = await _fs.collection('campaignGallery')
              .where('campaignId', isEqualTo: campaignId).get();
          return snap.docs.map(EvidenciaModel.fromFirestore).toList();
        },
      );

  Future<void> subirEvidencia(EvidenciaModel e) async {
    try {
      await HttpClient.instance.post('/api/campaign-gallery', data: {
        'id': e.id, 'campaign_id': e.campaignId, 'foto_url': e.fotoUrl,
        'descripcion': e.descripcion, 'subido_por': e.subidoPor,
      });
      AppLogger.i('>>> GALLERY OK MySQL: ${e.id}');
    } catch (err) { AppLogger.w('>>> GALLERY MySQL FAIL: $err'); }
    await _fs.collection('campaignGallery').doc(e.id).set({
      'id': e.id, 'campaignId': e.campaignId, 'fotoUrl': e.fotoUrl,
      'descripcion': e.descripcion, 'subidoPor': e.subidoPor,
      'fechaSubida': e.fechaSubida,
    });
  }

  Future<void> eliminarEvidencia(String id) async {
    try {
      await HttpClient.instance.delete('/api/campaign-gallery/$id');
      AppLogger.i('>>> GALLERY DELETE OK MySQL: $id');
    } catch (err) { AppLogger.w('>>> GALLERY DELETE MySQL FAIL: $err'); }
    await _fs.collection('campaignGallery').doc(id).delete();
  }
}
