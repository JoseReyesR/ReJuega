// (nuevo) Providers que alimentan las pantallas del donante.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../model/app_models.dart';
import '../data/repository/repo_utils.dart';
import 'data_providers.dart';

final campaignsProvider = FutureProvider<Resultado<List<CampaignModel>>>(
  (ref) => ref.watch(campaignRepositoryProvider).obtenerConOrigen(),
);

final campaignByIdProvider = FutureProvider.family<CampaignModel, String>(
  (ref, id) => ref.watch(campaignRepositoryProvider).obtenerPorId(id),
);

final eventsByCampaignProvider = FutureProvider.family<List<PickupEventModel>, String>(
  (ref, id) => ref.watch(puntoRecojoRepositoryProvider).obtenerEventosPorCampaign(id),
);

final materialsProvider = FutureProvider<List<MaterialModel>>(
  (ref) => ref.watch(materialRepositoryProvider).obtenerMateriales(),
);

final myDonationsProvider = FutureProvider.family<List<DonationModel>, String>(
  (ref, uid) => ref.watch(donationRepositoryProvider).obtenerPorUsuario(uid),
);

final myNotificationsProvider = FutureProvider.family<List<NotificacionModel>, String>(
  (ref, uid) => ref.watch(notificationRepositoryProvider).obtenerPorUsuario(uid),
);

final unreadCountProvider = FutureProvider.family<int, String>(
  (ref, uid) => ref.watch(notificationRepositoryProvider).contarNoLeidas(uid),
);
