// (modificado) Drawer final con todas las rutas conectadas (sin placeholders).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/router/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../state/auth_providers.dart';

class AppDrawer extends ConsumerWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(currentUserProvider);
    final profile = profileAsync.value;

    return Drawer(
      child: SafeArea(
        child: Column(
          children: [
            // (existente) Cabecera con datos del usuario y chip de rol.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              color: Theme.of(context).colorScheme.primaryContainer,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 28,
                    child: Text(
                      (profile?.nombre.isNotEmpty == true)
                          ? profile!.nombre[0].toUpperCase()
                          : '?',
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    profile?.nombre ?? 'Cargando...',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  Text(
                    profile?.correo ?? '',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 8),
                  if (profile != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.colorForRol(profile.rol),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        profile.rol,
                        style: const TextStyle(
                            color: Colors.white, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),

            // (modificado) Menú completo con navegación REAL a todas las pantallas.
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _item(context, Icons.home, 'Inicio', AppRoutes.home),
                  _item(context, Icons.dns, 'Pruebas del Servidor',
                      AppRoutes.test),
                  const Divider(),

                  // (modificado) Sección de gestión: Gestor + Admin.
                  if (profile?.esGestorOAdmin == true) ...[
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text('GESTIÓN',
                          style: TextStyle(fontSize: 12, color: Colors.grey)),
                    ),
                    ListTile(
                      leading: const Icon(Icons.dashboard),
                      title: const Text('Panel de Administración'),
                      onTap: () {
                        Navigator.pop(context);
                        context.go(AppRoutes.adminDashboard);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.campaign),
                      title: const Text('Gestión de Campañas'),
                      onTap: () {
                        Navigator.pop(context);
                        context.go(AppRoutes.campaignAdmin);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.volunteer_activism),
                      title: const Text('Revisar Donaciones'),
                      onTap: () {
                        Navigator.pop(context);
                        context.go(AppRoutes.donationAdmin);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.place),
                      title: const Text('Puntos de Recojo'),
                      onTap: () {
                        Navigator.pop(context);
                        context.go(AppRoutes.deliveryPointsAdmin);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.event),
                      title: const Text('Eventos de Recojo'),
                      onTap: () {
                        Navigator.pop(context);
                        context.go(AppRoutes.pickupEventsAdmin);
                      },
                    ),
                    ListTile(
                      leading: const Icon(Icons.photo_library),
                      title: const Text('Galería de Evidencias'),
                      onTap: () {
                        Navigator.pop(context);
                        context.go(AppRoutes.galleryAdmin);
                      },
                    ),
                    // (modificado) SOLO el Admin ve Gestión de Usuarios.
                    if (profile?.esAdministrador == true)
                      ListTile(
                        leading: const Icon(Icons.people),
                        title: const Text('Gestión de Usuarios'),
                        onTap: () {
                          Navigator.pop(context);
                          context.go(AppRoutes.userManagement);
                        },
                      ),
                    const Divider(),
                  ],

                  // (modificado) Sección personal para TODOS los roles.
                  const Padding(
                    padding: EdgeInsets.fromLTRB(16, 8, 16, 4),
                    child: Text('MI ESPACIO',
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ),
                  ListTile(
                    leading: const Icon(Icons.volunteer_activism),
                    title: const Text('Mis Donaciones'),
                    onTap: () {
                      Navigator.pop(context);
                      context.go(AppRoutes.misDonaciones);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.map),
                    title: const Text('Mapa de Puntos'),
                    onTap: () {
                      Navigator.pop(context);
                      context.go(AppRoutes.mapa);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.eco),
                    title: const Text('Mi Huella Ecológica'),
                    onTap: () {
                      Navigator.pop(context);
                      context.go(AppRoutes.huella);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.emoji_nature),
                    title: const Text('Impacto Ambiental'),
                    onTap: () {
                      Navigator.pop(context);
                      context.go(AppRoutes.impacto);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.notifications),
                    title: const Text('Notificaciones'),
                    onTap: () {
                      Navigator.pop(context);
                      context.go(AppRoutes.notificaciones);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.person),
                    title: const Text('Mi Perfil'),
                    onTap: () {
                      Navigator.pop(context);
                      context.go(AppRoutes.perfil);
                    },
                  ),
                  const Divider(),
                  ListTile(
                    leading: const Icon(Icons.logout, color: Colors.red),
                    title: const Text('Cerrar Sesión',
                        style: TextStyle(color: Colors.red)),
                    onTap: () async {
                      Navigator.pop(context);
                      await ref.read(authServiceProvider).signOut();
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(
      BuildContext context, IconData icon, String label, String route) {
    return ListTile(
      leading: Icon(icon),
      title: Text(label),
      onTap: () {
        Navigator.pop(context);
        context.go(route);
      },
    );
  }
}
