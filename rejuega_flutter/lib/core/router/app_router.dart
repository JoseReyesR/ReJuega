// (modificado) Router con guardias de sesión: sin login no se entra a la app.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models/app_models.dart';
import '../../presentation/layouts/shell_layout.dart';
import '../../presentation/screens/home/home_screen.dart';
import '../../presentation/screens/test/connectivity_test_screen.dart';
import '../../presentation/screens/test/data_layer_test_screen.dart';
import '../../presentation/screens/login/login_screen.dart';
import '../../presentation/screens/login/register_screen.dart';
import '../../presentation/screens/splash/splash_screen.dart';
import '../../presentation/screens/campaign/campaign_detail_screen.dart';
import '../../presentation/screens/donation/register_toy_screen.dart';
import '../../presentation/screens/donation/my_donations_screen.dart';
import '../../presentation/screens/donation/edit_donation_screen.dart';
import '../../presentation/screens/profile/profile_screen.dart';
import '../../presentation/screens/notification/notification_screen.dart';
import '../../presentation/screens/impact/mi_huella_ecologica_screen.dart';
import '../../presentation/screens/impact/impacto_ambiental_screen.dart';
import '../../presentation/screens/map/map_screen.dart';
import '../../presentation/screens/admin/admin_dashboard_screen.dart';
import '../../presentation/screens/admin/campaign_admin_screen.dart';
import '../../presentation/screens/admin/campaign_form_screen.dart';
import '../../presentation/screens/admin/donation_admin_screen.dart';
import '../../presentation/screens/admin/delivery_points_admin_screen.dart';
import '../../presentation/screens/admin/pickup_events_admin_screen.dart';
import '../../presentation/screens/admin/punto_form_screen.dart';
import '../../presentation/screens/admin/evento_form_screen.dart';
import '../../presentation/screens/admin/gallery_admin_screen.dart';
import '../../presentation/screens/admin/user_management_screen.dart';
import '../../state/auth_providers.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String home = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String test = '/test';
  static const String dataTest = '/datatest';
  static const String campaignDetail = '/campaign/:id';
  static const String donar = '/donar/:campaignId';
  static const String misDonaciones = '/mis-donaciones';
  static const String editarDonacion = '/editar-donacion/:id';
  static const String perfil = '/perfil';
  static const String notificaciones = '/notificaciones';
  static const String huella = '/huella';
  static const String impacto = '/impacto';
  static const String mapa = '/mapa';
  static const String adminDashboard = '/admin';
  static const String campaignAdmin = '/admin/campaigns';
  static const String campaignForm = '/admin/campaigns/:id';
  static const String donationAdmin = '/admin/donations';
  static const String deliveryPointsAdmin = '/admin/points';
  static const String puntoForm = '/admin/points/form/:id';
  static const String pickupEventsAdmin = '/admin/events';
  static const String eventoForm = '/admin/events/form/:id';
  static const String galleryAdmin = '/admin/gallery';
  static const String userManagement = '/admin/users';
}

final goRouterProvider = Provider<GoRouter>((ref) {
  final refresh = ref.watch(authRefreshProvider);

  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: refresh,
    debugLogDiagnostics: true,
    redirect: (context, state) {
      // (fix) Lectura SINCRÓNICA del usuario persistido.
      // (fix) Ya NO dependemos del AsyncValue de Riverpod: eso trababa el splash.
      final user = FirebaseAuth.instance.currentUser;
      final loc = state.matchedLocation;

      const publicRoutes = {AppRoutes.login, AppRoutes.register};

      // (fix) Diagnóstico: quítalo cuando confirmes que funciona.
      debugPrint('>>> ROUTER: loc=$loc user=${user?.email}');

      // (fix) Sin sesión: solo se permiten login/registro.
      if (user == null) {
        return publicRoutes.contains(loc) ? null : AppRoutes.login;
      }

      // (fix) Con sesión: nadie se queda en splash/login/registro.
      if (loc == AppRoutes.splash || publicRoutes.contains(loc)) {
        return AppRoutes.home;
      }

      return null;
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        name: 'splash',
        builder: (context, state) => const SplashScreen(),
      ),
      GoRoute(
        path: AppRoutes.login,
        name: 'login',
        builder: (context, state) => const LoginScreen(),
      ),
      GoRoute(
        path: AppRoutes.register,
        name: 'register',
        builder: (context, state) => const RegisterScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => ShellLayout(child: child),
        routes: [
          GoRoute(
            path: AppRoutes.home,
            name: 'home',
            builder: (context, state) => const HomeScreen(),
          ),
          GoRoute(
            path: AppRoutes.test,
            name: 'test',
            builder: (context, state) => const ConnectivityTestScreen(),
          ),
          GoRoute(
            path: AppRoutes.dataTest,
            name: 'datatest',
            builder: (context, state) => const DataLayerTestScreen(),
          ),
          GoRoute(
            path: AppRoutes.campaignDetail,
            name: 'campaignDetail',
            builder: (context, state) => CampaignDetailScreen(
              campaignId: state.pathParameters['id'] ?? '',
            ),
          ),
          GoRoute(
            path: AppRoutes.donar,
            name: 'donar',
            builder: (context, state) {
              final campaignId = state.pathParameters['campaignId'] ?? '';
              final campaignTitulo = (state.extra as String?) ?? '';
              return RegisterToyScreen(
                campaignId: campaignId,
                campaignTitulo: campaignTitulo,
              );
            },
          ),
          GoRoute(
            path: AppRoutes.misDonaciones,
            name: 'misDonaciones',
            builder: (context, state) => const MyDonationsScreen(),
          ),
          GoRoute(
            path: AppRoutes.editarDonacion,
            name: 'editarDonacion',
            builder: (context, state) => EditDonationScreen(
              donacion: state.extra as DonationModel,
            ),
          ),
          GoRoute(
            path: AppRoutes.perfil,
            name: 'perfil',
            builder: (context, state) => const ProfileScreen(),
          ),
          GoRoute(
            path: AppRoutes.notificaciones,
            name: 'notificaciones',
            builder: (context, state) => const NotificationScreen(),
          ),
          GoRoute(
            path: AppRoutes.huella,
            name: 'huella',
            builder: (context, state) => const MiHuellaEcologicaScreen(),
          ),
          GoRoute(
            path: AppRoutes.impacto,
            name: 'impacto',
            builder: (context, state) => const ImpactoAmbientalScreen(),
          ),
          GoRoute(
            path: AppRoutes.mapa,
            name: 'mapa',
            builder: (context, state) => const MapScreen(),
          ),
          GoRoute(
            path: AppRoutes.adminDashboard,
            name: 'adminDashboard',
            builder: (context, state) => const AdminDashboardScreen(),
          ),
          GoRoute(
            path: AppRoutes.campaignAdmin,
            name: 'campaignAdmin',
            builder: (context, state) => const CampaignAdminScreen(),
          ),
          GoRoute(
            path: AppRoutes.campaignForm,
            name: 'campaignForm',
            builder: (context, state) {
              final id = state.pathParameters['id'] ?? 'new';
              final titulo = (state.extra as String?) ?? '';
              return CampaignFormScreen(campaignId: id, campaignTitulo: titulo);
            },
          ),
          GoRoute(
            path: AppRoutes.donationAdmin,
            name: 'donationAdmin',
            builder: (context, state) => const DonationAdminScreen(),
          ),
          GoRoute(
            path: AppRoutes.deliveryPointsAdmin,
            name: 'deliveryPointsAdmin',
            builder: (context, state) => const DeliveryPointsAdminScreen(),
          ),
          GoRoute(
            path: AppRoutes.puntoForm,
            name: 'puntoForm',
            builder: (context, state) => PuntoFormScreen(
              puntoId: state.pathParameters['id'] ?? 'new',
            ),
          ),
          GoRoute(
            path: AppRoutes.pickupEventsAdmin,
            name: 'pickupEventsAdmin',
            builder: (context, state) => const PickupEventsAdminScreen(),
          ),
          GoRoute(
            path: AppRoutes.eventoForm,
            name: 'eventoForm',
            builder: (context, state) => EventoFormScreen(
              eventoId: state.pathParameters['id'] ?? 'new',
            ),
          ),
          GoRoute(
            path: AppRoutes.galleryAdmin,
            name: 'galleryAdmin',
            builder: (context, state) => const GalleryAdminScreen(),
          ),
          GoRoute(
            path: AppRoutes.userManagement,
            name: 'userManagement',
            builder: (context, state) => const UserManagementScreen(),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => Scaffold(
      body: Center(child: Text('Ruta no encontrada: ${state.uri}')),
    ),
  );
});
