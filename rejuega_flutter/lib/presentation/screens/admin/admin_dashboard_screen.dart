import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../state/auth_providers.dart';
import '../../../state/campaign_providers.dart';
import '../../../state/data_providers.dart';

class AdminDashboardScreen extends ConsumerWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(currentUserProvider).value;
    final campanas = ref.watch(campaignsProvider).value?.data ?? [];
    final donaciones = ref.watch(allDonationsProvider).value ?? [];
    final pendientes = donaciones.where((d) => d.estadoTrazabilidad == 'Pendiente').length;
    final enRevision = donaciones.where((d) => d.estadoTrazabilidad == 'En Revision').length;

    return Scaffold(
      appBar: AppBar(title: const Text('Panel de Administración')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bienvenido, ${perfil?.nombre ?? ""}',
                      style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 4),
                  Text('Rol: ${perfil?.rol ?? ""}',
                      style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _statCard(context, '${campanas.length}', 'Campañas', Icons.campaign, Colors.green),
              const SizedBox(width: 8),
              _statCard(context, '$pendientes', 'Pendientes', Icons.hourglass_empty, Colors.orange),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _statCard(context, '$enRevision', 'En Revisión', Icons.rate_review, Colors.blue),
              const SizedBox(width: 8),
              _statCard(context, '${donaciones.length}', 'Total', Icons.volunteer_activism, Colors.teal),
            ],
          ),
          const SizedBox(height: 24),
          Text('Gestión', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          // (modificado) Todas las navegaciones usan push() en lugar de go()
          _menuItem(context, Icons.campaign, 'Gestión de Campañas', AppRoutes.campaignAdmin),
          _menuItem(context, Icons.volunteer_activism, 'Revisar Donaciones', AppRoutes.donationAdmin),
          _menuItem(context, Icons.place, 'Puntos de Recojo', AppRoutes.deliveryPointsAdmin),
          _menuItem(context, Icons.event, 'Eventos de Recojo', AppRoutes.pickupEventsAdmin),
          _menuItem(context, Icons.photo_library, 'Galería de Evidencias', AppRoutes.galleryAdmin),
          if (perfil?.esAdministrador == true)
            _menuItem(context, Icons.people, 'Gestión de Usuarios', AppRoutes.userManagement),
        ],
      ),
    );
  }

  Widget _statCard(BuildContext context, String valor, String label, IconData icon, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(valor, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
                  Text(label, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // (modificado) _menuItem usa push() en lugar de go()
  Widget _menuItem(BuildContext context, IconData icon, String label, String route) {
    return Card(
      child: ListTile(
        leading: Icon(icon),
        title: Text(label),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => context.push(route), // (modificado) push, no go
      ),
    );
  }
}
