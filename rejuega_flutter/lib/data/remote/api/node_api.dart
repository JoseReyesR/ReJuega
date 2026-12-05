// (nuevo) Equivalentes a NodeApiService.kt de Retrofit, pero con dio.
import '../model/node_dtos.dart';
import '../model/parse_utils.dart';
import 'http_client.dart';

class NodeApi {
  // ---------- MATERIALES ----------
  Future<List<MaterialNodeDto>> getMateriales() async {
    final r = await HttpClient.instance.get('/api/materiales');
    _check(r.statusCode);
    return ApiListResponse.fromJson(Map<String, dynamic>.from(r.data), MaterialNodeDto.fromJson).data;
  }

  Future<MaterialNodeDto> getMaterial(String id) async {
    final r = await HttpClient.instance.get('/api/materiales/$id');
    _check(r.statusCode);
    return MaterialNodeDto.fromJson(Map<String, dynamic>.from(r.data['data']));
  }

  // ---------- CAMPAÑAS ----------
  Future<List<CampaignNodeDto>> getCampaigns({String? estado}) async {
    print('>>> API: GET /api/campaigns ${estado != null ? "?estado=$estado" : ""}');

    final r = await HttpClient.instance.get(
      '/api/campaigns',
      queryParameters: estado == null ? null : {'estado': estado},
    );

    print('>>> API: Status ${r.statusCode}');
    print('>>> API: Response type: ${r.data.runtimeType}');

    if (r.statusCode == null || r.statusCode! < 200 || r.statusCode! >= 300) {
      throw Exception('HTTP ${r.statusCode}');
    }

    final responseData = r.data;
    print('>>> API: Response keys: ${responseData is Map ? responseData.keys.toList() : "NOT A MAP"}');

    if (responseData is Map) {
      print('>>> API: success=${responseData['success']}, count=${responseData['count']}');
      print('>>> API: data is ${responseData['data']?.runtimeType}, length=${(responseData['data'] as List?)?.length ?? 0}');
    }

    final result = ApiListResponse.fromJson(
      Map<String, dynamic>.from(responseData as Map),
      CampaignNodeDto.fromJson,
    );

    print('>>> API: Parsed ${result.data.length} campaigns');
    return result.data;
  }

  Future<CampaignNodeDto> getCampaign(String id) async {
    final r = await HttpClient.instance.get('/api/campaigns/$id');
    _check(r.statusCode);
    return CampaignNodeDto.fromJson(Map<String, dynamic>.from(r.data['data']));
  }

  Future<void> createCampaign(CampaignNodeDto dto) async {
    final r = await HttpClient.instance.post('/api/campaigns', data: dto.toJson());
    _check(r.statusCode);
  }

  Future<void> updateCampaign(String id, CampaignNodeDto dto) async {
    final r = await HttpClient.instance.put('/api/campaigns/$id', data: dto.toJson());
    _check(r.statusCode);
  }

  Future<void> updateCampaignEstado(String id, String estado) async {
    final r = await HttpClient.instance.put('/api/campaigns/$id/estado', data: {'estado': estado});
    _check(r.statusCode);
  }

  // ---------- DONACIONES ----------
  Future<DonationNodeDto> getDonation(String id) async {
    final r = await HttpClient.instance.get('/api/donations/$id');
    _check(r.statusCode);
    return DonationNodeDto.fromJson(Map<String, dynamic>.from(r.data['data']));
  }

  Future<List<DonationNodeDto>> getDonations({String? userId, String? campaignId}) async {
    final r = await HttpClient.instance.get('/api/donations', queryParameters: {
      if (userId != null) 'user_id': userId,
      if (campaignId != null) 'campaign_id': campaignId,
    });
    _check(r.statusCode);
    return ApiListResponse.fromJson(Map<String, dynamic>.from(r.data), DonationNodeDto.fromJson).data;
  }

  Future<void> createDonation(DonationNodeDto dto) async {
    final r = await HttpClient.instance.post('/api/donations', data: dto.toJson());
    _check(r.statusCode);
  }

  Future<void> updateDonation(dynamic arg1, [DonationNodeDto? arg2]) async {
    if (arg1 is DonationNodeDto) {
      final r = await HttpClient.instance.put('/api/donations/${arg1.id}', data: arg1.toJson());
      _check(r.statusCode);
    } else if (arg1 is String && arg2 != null) {
      final r = await HttpClient.instance.put('/api/donations/$arg1', data: arg2.toJson());
      _check(r.statusCode);
    }
  }

  Future<void> updateDonationEstado(String id, String estado, String cambiadoPor, {String? motivo}) async {
    final r = await HttpClient.instance.put('/api/donations/$id/estado', data: {
      'estado_trazabilidad': estado,
      'cambiado_por': cambiadoPor,
      if (motivo != null) 'motivo_rechazo': motivo,
    });
    _check(r.statusCode);
  }

  Future<void> updateDonationStatus(String id, String estado, String cambiadoPor, {String? motivo}) =>
      updateDonationEstado(id, estado, cambiadoPor, motivo: motivo);

  Future<void> deleteDonation(String id) async {
    final r = await HttpClient.instance.delete('/api/donations/$id');
    _check(r.statusCode);
  }

  // ---------- PUNTOS Y EVENTOS ----------
  Future<List<DeliveryPointNodeDto>> getDeliveryPoints() async {
    final r = await HttpClient.instance.get('/api/delivery-points');
    _check(r.statusCode);
    return ApiListResponse.fromJson(Map<String, dynamic>.from(r.data), DeliveryPointNodeDto.fromJson).data;
  }

  Future<void> createDeliveryPoint(DeliveryPointNodeDto dto) async {
    final r = await HttpClient.instance.post('/api/delivery-points', data: dto.toJson());
    _check(r.statusCode);
  }

  Future<void> updateDeliveryPoint(DeliveryPointNodeDto dto) async {
    final r = await HttpClient.instance.put('/api/delivery-points/${dto.id}', data: dto.toJson());
    _check(r.statusCode);
  }

  Future<void> deleteDeliveryPoint(String id) async {
    final r = await HttpClient.instance.delete('/api/delivery-points/$id');
    _check(r.statusCode);
  }

  Future<List<PickupEventNodeDto>> getPickupEvents({String? campaignId}) async {
    final r = await HttpClient.instance.get(
      '/api/pickup-events',
      queryParameters: campaignId == null ? null : {'campaign_id': campaignId},
    );
    _check(r.statusCode);
    return ApiListResponse.fromJson(Map<String, dynamic>.from(r.data), PickupEventNodeDto.fromJson).data;
  }

  Future<void> createPickupEvent(PickupEventNodeDto dto) async {
    final r = await HttpClient.instance.post('/api/pickup-events', data: dto.toJson());
    _check(r.statusCode);
  }

  Future<void> updatePickupEvent(PickupEventNodeDto dto) async {
    final r = await HttpClient.instance.put('/api/pickup-events/${dto.id}', data: dto.toJson());
    _check(r.statusCode);
  }

  Future<void> deletePickupEvent(String id) async {
    final r = await HttpClient.instance.delete('/api/pickup-events/$id');
    _check(r.statusCode);
  }

  // ---------- GALERÍA ----------
  Future<List<GalleryNodeDto>> getGallery(String campaignId) async {
    final r = await HttpClient.instance.get('/api/campaign-gallery/campaign/$campaignId');
    _check(r.statusCode);
    return ApiListResponse.fromJson(Map<String, dynamic>.from(r.data), GalleryNodeDto.fromJson).data;
  }

  Future<List<GalleryNodeDto>> getCampaignGallery(String campaignId) => getGallery(campaignId);

  Future<void> createCampaignGallery(GalleryNodeDto dto) async {
    final r = await HttpClient.instance.post('/api/campaign-gallery', data: dto.toJson());
    _check(r.statusCode);
  }

  Future<void> deleteCampaignGallery(String id) async {
    final r = await HttpClient.instance.delete('/api/campaign-gallery/$id');
    _check(r.statusCode);
  }

  // ---------- USUARIOS ----------
  Future<List<UserNodeDto>> getUsers({String? rol}) async {
    final r = await HttpClient.instance.get(
      '/api/users',
      queryParameters: rol == null ? null : {'rol': rol},
    );
    _check(r.statusCode);
    return ApiListResponse.fromJson(Map<String, dynamic>.from(r.data), UserNodeDto.fromJson).data;
  }

  Future<UserNodeDto> getUser(String uid) async {
    final r = await HttpClient.instance.get('/api/users/$uid');
    _check(r.statusCode);
    return UserNodeDto.fromJson(Map<String, dynamic>.from(r.data['data']));
  }

  // ---------- NOTIFICACIONES ----------
  Future<List<NotificationNodeDto>> getNotifications(String uid) async {
    final r = await HttpClient.instance.get('/api/notifications/user/$uid');
    _check(r.statusCode);
    return ApiListResponse.fromJson(Map<String, dynamic>.from(r.data), NotificationNodeDto.fromJson).data;
  }

  Future<int> getUnreadCount(String uid) async {
    final r = await HttpClient.instance.get('/api/notifications/user/$uid/unread-count');
    _check(r.statusCode);
    final data = r.data['data'];
    if (data is Map) return parseInt(data['count']);
    return 0;
  }

  Future<int> getUnreadNotificationCount(String uid) => getUnreadCount(uid);

  Future<void> markRead(String id) async {
    final r = await HttpClient.instance.put('/api/notifications/$id/read');
    _check(r.statusCode);
  }

  Future<void> markNotificationAsRead(String id) => markRead(id);

  Future<void> markAllRead(String uid) async {
    final r = await HttpClient.instance.put('/api/notifications/user/$uid/read-all');
    _check(r.statusCode);
  }

  Future<void> markAllNotificationsAsRead(String uid) => markAllRead(uid);

  Future<void> createNotification(NotificationNodeDto dto) async {
    final r = await HttpClient.instance.post('/api/notifications', data: dto.toJson());
    _check(r.statusCode);
  }

  Future<void> deleteNotification(String id) async {
    final r = await HttpClient.instance.delete('/api/notifications/$id');
    _check(r.statusCode);
  }

  void _check(int? status) {
    if (status == null || status < 200 || status >= 300) {
      throw Exception('HTTP $status');
    }
  }
}
