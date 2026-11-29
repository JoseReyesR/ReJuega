// (nuevo) Providers únicos de cada repositorio (equivalente al AppContainer de Kotlin).
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/app_models.dart';
import '../data/models/user_model.dart';
import '../data/repositories/campaign_repository.dart';
import '../data/repositories/donation_repository.dart';
import '../data/repositories/gallery_repository.dart';
import '../data/repositories/material_repository.dart';
import '../data/repositories/notification_repository.dart';
import '../data/repositories/punto_recojo_repository.dart';
import '../data/repositories/user_repository.dart';
import '../data/services/node_api.dart';

final nodeApiProvider = Provider<NodeApi>((ref) => NodeApi());
final campaignRepositoryProvider = Provider<CampaignRepository>((ref) => CampaignRepository());
final donationRepositoryProvider = Provider<DonationRepository>((ref) => DonationRepository());
final materialRepositoryProvider = Provider<MaterialRepository>((ref) => MaterialRepository());
final notificationRepositoryProvider = Provider<NotificationRepository>((ref) => NotificationRepository());
final puntoRecojoRepositoryProvider = Provider<PuntoRecojoRepository>((ref) => PuntoRecojoRepository());
final galleryRepositoryProvider = Provider<GalleryRepository>((ref) => GalleryRepository());
final userRepositoryProvider = Provider<UserRepository>((ref) => UserRepository());

// (nuevo) Lista de todos los usuarios (para gestión admin).
final allUsersProvider = FutureProvider<List<UserModel>>(
  (ref) => ref.watch(userRepositoryProvider).obtenerTodos(),
);

// (nuevo) Todos los puntos de recojo (para admin).
final allDeliveryPointsProvider = FutureProvider<List<PuntoEntregaModel>>(
  (ref) => ref.watch(puntoRecojoRepositoryProvider).obtenerTodosPuntos(),
);

// (nuevo) Todas las donaciones (para revisión admin).
final allDonationsProvider = FutureProvider<List<DonationModel>>(
  (ref) => ref.watch(donationRepositoryProvider).obtenerTodas(),
);

// (nuevo) Galería por campaña.
final galleryByCampaignProvider = FutureProvider.family<List<EvidenciaModel>, String>(
  (ref, campaignId) => ref.watch(galleryRepositoryProvider).obtenerPorCampaign(campaignId),
);

// (nuevo) Todos los eventos de recojo activos.
final pickupEventsProvider = FutureProvider<List<PickupEventModel>>(
  (ref) => ref.watch(puntoRecojoRepositoryProvider).obtenerTodosEventos(),
);

// (nuevo) Todos los eventos de recojo (alias).
final allPickupEventsProvider = FutureProvider<List<PickupEventModel>>(
  (ref) => ref.watch(puntoRecojoRepositoryProvider).obtenerTodosEventos(),
);
