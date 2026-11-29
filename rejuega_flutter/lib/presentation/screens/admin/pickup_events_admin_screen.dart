// (modificado) Lista de eventos que navega a pantalla completa (sin popups).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/date_utils.dart';
import '../../../state/data_providers.dart';

class PickupEventsAdminScreen extends ConsumerWidget {
  const PickupEventsAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final eventosAsync = ref.watch(allPickupEventsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Eventos de Recojo')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.eventoForm
            .replaceFirst(':id', 'new')),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: eventosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (lista) {
          if (lista.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.event, size: 64, color: Colors.grey),
                  SizedBox(height: 8),
                  Text('No hay eventos de recojo.'),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(allPickupEventsProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: lista.length,
              itemBuilder: (ctx, i) {
                final e = lista[i];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Colors.blue,
                      child: const Icon(Icons.event, color: Colors.white),
                    ),
                    title: Text(e.nombre,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.lugar),
                        Text(
                          '${AppDateUtils.fechaVisible(e.fecha)} a las ${e.hora}',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.edit),
                    onTap: () => context.push(AppRoutes.eventoForm
                        .replaceFirst(':id', e.id)),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
