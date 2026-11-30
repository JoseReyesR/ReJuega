// (modificado) Usa goRouterProvider (con guardias) en lugar del router estático.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'view/router/app_router.dart';
import 'view/theme/app_theme.dart';
import 'data/remote/firebase/fcm_service.dart';
import 'viewmodel/auth_providers.dart';

class ReJuegaApp extends ConsumerWidget {
  const ReJuegaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // (nuevo) Inicializar FCM cuando hay sesión.
    final user = ref.watch(currentUserProvider).value;
    if (user != null) {
      FcmService().inicializar(user.uid);
    }

    return MaterialApp.router(
      title: 'ReJuega',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: ref.watch(goRouterProvider),
    );
  }
}
