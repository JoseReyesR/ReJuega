// (modificado) Lista de eventos con filtro por campaña y navegación a pantalla completa.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../core/utils/date_utils.dart';
import '../../../state/campaign_providers.dart';
import '../../../state/data_providers.dart';

class PickupEventsAdminScreen extends ConsumerStatefulWidget {
  const PickupEventsAdminScreen({super.key});
  @override
  ConsumerState<PickupEventsAdminScreen> createState() => _PickupEventsAdminScreenState();
}

class _PickupEventsAdminScreenState extends ConsumerState<PickupEventsAdminScreen> {
  String? _filtroCampaignId;

  @override
  Widget build(BuildContext context) {
    final eventosAsync = ref.watch(allPickupEventsProvider);
    final campanasAsync = ref.watch(campaignsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Eventos de Recojo')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(AppRoutes.eventoForm.replaceFirst(':id', 'new')),
        icon: const Icon(Icons.add), label: const Text('Nuevo'),
      ),
      body: Column(
        children: [
          // (nuevo) Filtro por campaña.
          campanasAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const SizedBox.shrink(),
            data: (res) => Padding(
              padding: const EdgeInsets.all(12),
              child: DropdownButtonFormField<String>(
                value: _filtroCampaignId,
                decoration: const InputDecoration(labelText: 'Filtrar por campaña', border: OutlineInputBorder()),
                items: [
                  const DropdownMenuItem(value: null, child: Text('Todas las campañas')),
                  ...res.data.map((c) => DropdownMenuItem(value: c.id, child: Text(c.titulo, overflow: TextOverflow.ellipsis))),
                ],
                onChanged: (v) => setState(() => _filtroCampaignId = v),
              ),
            ),
          ),
          Expanded(
            child: eventosAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (lista) {
                final filtrada = _filtroCampaignId == null
                    ? lista
                    : lista.where((e) => e.campaignId == _filtroCampaignId).toList();
                if (filtrada.isEmpty) return const Center(child: Text('No hay eventos para este filtro.'));
                return RefreshIndicator(
                  onRefresh: () async => ref.invalidate(allPickupEventsProvider),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtrada.length,
                    itemBuilder: (ctx, i) {
                      final e = filtrada[i];
                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(backgroundColor: Colors.blue, child: Icon(Icons.event, color: Colors.white)),
                          title: Text(e.nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text('${e.lugar}\n${AppDateUtils.fechaVisible(e.fecha)} a las ${e.hora}'),
                          isThreeLine: true,
                          trailing: const Icon(Icons.edit),
                          onTap: () => context.push(AppRoutes.eventoForm.replaceFirst(':id', e.id)),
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
