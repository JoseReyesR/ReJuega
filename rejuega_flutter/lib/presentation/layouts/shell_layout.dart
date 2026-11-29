// (modificado) Toolbar segmentado por rol:
// (modificado) - La hojita (Mi Huella Ecológica) SOLO aparece para Donante.
// (modificado) - Campana y logout aparecen para todos los roles.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
import '../../state/auth_providers.dart';
import '../../state/campaign_providers.dart';
import '../widgets/app_drawer.dart';

class ShellLayout extends ConsumerWidget {
  final Widget child;
  const ShellLayout({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProvider).value;
    final esGestorOAdmin = profile?.esGestorOAdmin ?? false;
    final uid = profile?.uid;
    final unread =
        uid == null ? 0 : (ref.watch(unreadCountProvider(uid)).value ?? 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text('ReJuega', style: TextStyle(fontWeight: FontWeight.bold)),
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        actions: [
          // (modificado) Hojita de Huella Ecológica: SOLO rol Donante.
          if (profile != null && !esGestorOAdmin)
            IconButton(
              icon: const Icon(Icons.eco),
              tooltip: 'Mi Huella Ecológica',
              onPressed: () => context.push(AppRoutes.huella),
            ),
          // (existente) Campana con badge: todos los roles.
          IconButton(
            icon: Badge(
              isLabelVisible: unread > 0,
              label: Text('$unread'),
              child: const Icon(Icons.notifications),
            ),
            tooltip: 'Notificaciones',
            onPressed: () => context.push(AppRoutes.notificaciones),
          ),
          // (existente) Logout: todos los roles.
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Cerrar sesión',
            onPressed: () => ref.read(authServiceProvider).signOut(),
          ),
        ],
      ),
      drawer: const AppDrawer(),
      body: child,
    );
  }
}
