// (modificado) Lista de puntos con búsqueda y navegación a pantalla completa.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../viewmodel/data_providers.dart';

class DeliveryPointsAdminScreen extends ConsumerStatefulWidget {
  const DeliveryPointsAdminScreen({super.key});

  @override
  ConsumerState<DeliveryPointsAdminScreen> createState() =>
      _DeliveryPointsAdminScreenState();
}

class _DeliveryPointsAdminScreenState
    extends ConsumerState<DeliveryPointsAdminScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final puntosAsync = ref.watch(allDeliveryPointsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Puntos de Recojo')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.puntoForm
            .replaceFirst(':id', 'new')),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Buscar por nombre o dirección',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: puntosAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (lista) {
                final filtrada = _query.isEmpty
                    ? lista
                    : lista
                        .where((p) =>
                            p.nombre.toLowerCase().contains(_query) ||
                            p.direccion.toLowerCase().contains(_query))
                        .toList();

                if (filtrada.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.place, size: 64, color: Colors.grey),
                        SizedBox(height: 8),
                        Text('No hay puntos de recojo para este filtro.'),
                      ],
                    ),
                  );
                }
                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(allDeliveryPointsProvider),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtrada.length,
                    itemBuilder: (ctx, i) {
                      final p = filtrada[i];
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
          ),
        ],
      ),
    );
  }
}
