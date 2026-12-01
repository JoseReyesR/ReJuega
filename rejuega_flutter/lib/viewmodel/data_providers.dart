// (nuevo) Providers únicos de cada repositorio (equivalente al AppContainer de Kotlin).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../model/app_models.dart';
import '../model/user_model.dart';
import '../data/repository/campaign_repository.dart';
import '../data/repository/donation_repository.dart';
import '../data/repository/gallery_repository.dart';
import '../data/repository/material_repository.dart';
import '../data/repository/notification_repository.dart';
import '../data/repository/punto_recojo_repository.dart';
import '../data/repository/user_repository.dart';
import '../data/remote/api/node_api.dart';

final nodeApiProvider = Provider<NodeApi>((ref) => NodeApi());
final campaignRepositoryProvider = Provider<CampaignRepository>((ref) => CampaignRepository());
final donationRepositoryProvider = Provider<DonationRepository>((ref) => DonationRepository());
final materialRepositoryProvider = Provider<MaterialRepository>((ref) => MaterialRepository());
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) => NotificationRepository());
final puntoRecojoRepositoryProvider = Provider<PuntoRecojoRepository>((ref) => PuntoRecojoRepository());
final galleryRepositoryProvider = Provider<GalleryRepository>((ref) => GalleryRepository());
final userRepositoryProvider = Provider<UserRepository>((ref) => UserRepository());

final allUsersProvider = FutureProvider<List<UserModel>>(
  (ref) => ref.watch(userRepositoryProvider).obtenerTodos(),
);

final allDeliveryPointsProvider = FutureProvider<List<PuntoEntregaModel>>(
  (ref) => ref.watch(puntoRecojoRepositoryProvider).obtenerTodosPuntos(),
);

final allDonationsProvider = FutureProvider<List<DonationModel>>(
  (ref) => ref.watch(donationRepositoryProvider).obtenerTodas(),
);

final galleryByCampaignProvider = FutureProvider.family<List<EvidenciaModel>, String>(
  (ref, campaignId) => ref.watch(galleryRepositoryProvider).obtenerPorCampaign(campaignId),
);

final pickupEventsProvider = FutureProvider<List<PickupEventModel>>(
  (ref) => ref.watch(puntoRecojoRepositoryProvider).obtenerTodosEventos(),
);

final allPickupEventsProvider = FutureProvider<List<PickupEventModel>>(
  (ref) => ref.watch(puntoRecojoRepositoryProvider).obtenerTodosEventos(),
);
