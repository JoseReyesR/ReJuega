// (modificado) Lista de campañas usando context.push para apilar en navegación.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../view/router/app_router.dart';
import '../../../viewmodel/campaign_providers.dart';
import '../../../viewmodel/data_providers.dart';

class CampaignAdminScreen extends ConsumerWidget {
  const CampaignAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campanasAsync = ref.watch(campaignsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Gestión de Campañas')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push(
          AppRoutes.campaignForm.replaceFirst(':id', 'new'),
          extra: '',
        ),
        icon: const Icon(Icons.add),
        label: const Text('Nueva'),
      ),
      body: campanasAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (resultado) {
          final lista = resultado.data;
          if (lista.isEmpty) {
            return const Center(child: Text('No hay campañas aún.'));
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(campaignsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: lista.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, i) {
                final c = lista[i];
                final activa = c.estado == 'Activa';
                return Card(
                  child: ListTile(
                    title: Text(c.titulo, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${c.estado} · ${c.fechaInicio} → ${c.fechaFin}'),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: activa ? Colors.green.shade100 : Colors.red.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(c.estado, style: TextStyle(color: activa ? Colors.green : Colors.red)),
                    ),
                    onTap: () => context.push(
                      AppRoutes.campaignForm.replaceFirst(':id', c.id),
                      extra: c.titulo,
                    ),
                    onLongPress: () => _mostrarAcciones(context, ref, c.id, c.titulo, c.estado),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _mostrarAcciones(BuildContext context, WidgetRef ref, String id, String titulo, String estado) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Editar'),
              onTap: () {
                Navigator.pop(ctx);
                context.push(
                  AppRoutes.campaignForm.replaceFirst(':id', id),
                  extra: titulo,
                );
              },
            ),
            ListTile(
              leading: Icon(estado == 'Activa' ? Icons.lock : Icons.lock_open),
              title: Text(estado == 'Activa' ? 'Cerrar campaña' : 'Reabrir campaña'),
              onTap: () async {
                Navigator.pop(ctx);
                final nuevo = estado == 'Activa' ? 'Cerrada' : 'Activa';
                await ref.read(campaignRepositoryProvider).cambiarEstado(id, nuevo);
                ref.invalidate(campaignsProvider);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Campaña ahora está $nuevo')),
                  );
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Eliminar', style: TextStyle(color: Colors.red)),
              onTap: () async {
                Navigator.pop(ctx);

                final confirmar = await showDialog<bool>(
                  context: context,
                  builder: (dialogCtx) => AlertDialog(
                    title: const Text('Eliminar campaña'),
                    content: Text('¿Seguro que deseas eliminar "$titulo"? Se borrarán todas sus donaciones asociadas.'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogCtx, false),
                        child: const Text('Cancelar'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(dialogCtx, true),
                        child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
                      ),
                    ],
                  ),
                );

                if (confirmar == true) {
                  await ref.read(campaignRepositoryProvider).eliminarCampaign(id);
                  ref.invalidate(campaignsProvider);

                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Campaña eliminada ✅')),
                    );
                  }
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}
