// (modificado) Lista de puntos que navega a pantalla completa (sin popups).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../state/data_providers.dart';

class DeliveryPointsAdminScreen extends ConsumerWidget {
  const DeliveryPointsAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final puntosAsync = ref.watch(allDeliveryPointsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Puntos de Recojo')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.puntoForm
            .replaceFirst(':id', 'new')),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: puntosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (lista) {
          if (lista.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.place, size: 64, color: Colors.grey),
                  SizedBox(height: 8),
                  Text('No hay puntos de recojo.'),
                ],
              ),
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(allDeliveryPointsProvider),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: lista.length,
              itemBuilder: (ctx, i) {
                final p = lista[i];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: p.activo ? Colors.green : Colors.grey,
                      child: const Icon(Icons.place, color: Colors.white),
                    ),
                    title: Text(p.nombre,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.direccion, maxLines: 2, overflow: TextOverflow.ellipsis),
                        Text(p.horario, style: Theme.of(ctx).textTheme.bodySmall),
                      ],
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.edit),
                    onTap: () => context.push(AppRoutes.puntoForm
                        .replaceFirst(':id', p.id)),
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
