// (modificado) Lista de donaciones con filtro por campaña y nombre de campaña visible.
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/models/app_models.dart';
import '../../../state/auth_providers.dart';
import '../../../state/campaign_providers.dart';
import '../../../state/data_providers.dart';

class DonationAdminScreen extends ConsumerStatefulWidget {
  const DonationAdminScreen({super.key});

  @override
  ConsumerState<DonationAdminScreen> createState() => _DonationAdminScreenState();
}

class _DonationAdminScreenState extends ConsumerState<DonationAdminScreen> {
  String? _selectedCampaignId;

  @override
  Widget build(BuildContext context) {
    final listaAsync = ref.watch(allDonationsProvider);
    final campanasAsync = ref.watch(campaignsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Revisar Donaciones')),
      body: Column(
        children: [
          // (nuevo) Filtro por campaña
          campanasAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (e, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Error al cargar campañas: $e'),
            ),
            data: (resultado) {
              final campanas = resultado.data;
              return Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  value: _selectedCampaignId,
                  decoration: const InputDecoration(
                    labelText: 'Filtrar por campaña',
                    border: OutlineInputBorder(),
                  ),
                  isExpanded: true,
                  items: [
                    const DropdownMenuItem(
                      value: null,
                      child: Text('Todas las campañas'),
                    ),
                    ...campanas.map((c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.titulo, overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (value) {
                    setState(() {
                      _selectedCampaignId = value;
                    });
                  },
                ),
              );
            },
          ),

          // (nuevo) Lista de donaciones filtradas
          Expanded(
            child: listaAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (lista) {
                // (nuevo) Filtrar por campaña si hay una seleccionada
                final filtradas = _selectedCampaignId == null
                    ? lista
                    : lista.where((d) => d.campaignFirestoreId == _selectedCampaignId).toList();

                if (filtradas.isEmpty) {
                  return Center(
                    child: Text(
                      _selectedCampaignId == null
                          ? 'No hay donaciones.'
                          : 'No hay donaciones para esta campaña.',
                    ),
                  );
                }

                final ordenadas = [...filtradas]
                  ..sort((a, b) => b.fechaRegistro.compareTo(a.fechaRegistro));

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(allDonationsProvider);
                    ref.invalidate(campaignsProvider);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: ordenadas.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (ctx, i) => _DonationRow(
                      d: ordenadas[i],
                      campanas: campanasAsync.value?.data ?? [],
                    ),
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

// (modificado) Tarjeta de donación que muestra el nombre de la campaña
class _DonationRow extends ConsumerWidget {
  final DonationModel d;
  final List<CampaignModel> campanas;

  const _DonationRow({required this.d, required this.campanas});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // (nuevo) Buscar el nombre de la campaña
    final campana = campanas.firstWhere(
      (c) => c.id == d.campaignFirestoreId,
      orElse: () => CampaignModel(
        id: '',
        titulo: d.campaignTitulo.isNotEmpty ? d.campaignTitulo : 'Campaña desconocida',
        descripcion: '',
        fechaInicio: '',
        fechaFin: '',
        estado: '',
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: d.fotoUrl,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const Icon(Icons.toys, size: 40),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.nombre,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      // (nuevo) Mostrar nombre de la campaña
                      Row(
                        children: [
                          Icon(Icons.campaign,
                              size: 14,
                              color: Theme.of(context).colorScheme.primary),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              campana.titulo,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).colorScheme.primary,
                                fontWeight: FontWeight.w500,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      Text(AppDateUtils.fechaHora(d.fechaRegistro),
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
                _chip(d.estadoTrazabilidad),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (d.estadoTrazabilidad == 'Pendiente')
                  FilledButton.tonal(
                    onPressed: () => _avanzar(ref, 'En Revision'),
                    child: const Text('Revisar'),
                  ),
                if (d.estadoTrazabilidad == 'En Revision')
                  FilledButton(
                    onPressed: () => _avanzar(ref, 'Aprobado'),
                    child: const Text('Aprobar'),
                  ),
                if (d.estadoTrazabilidad == 'Aprobado')
                  FilledButton(
                    onPressed: () => _avanzar(ref, 'Entregado'),
                    child: const Text('Marcar Entregado'),
                  ),
                if (['Pendiente', 'En Revision'].contains(d.estadoTrazabilidad))
                  OutlinedButton(
                    onPressed: () => _rechazar(ref, context),
                    style:
                        OutlinedButton.styleFrom(foregroundColor: Colors.red),
                    child: const Text('Rechazar'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String estado) {
    final c = _color(estado);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(estado,
          style: TextStyle(
              color: c, fontSize: 11, fontWeight: FontWeight.w600)),
    );
  }

  Color _color(String e) {
    switch (e) {
      case 'Pendiente':
        return Colors.orange;
      case 'En Revision':
        return Colors.blue;
      case 'Aprobado':
        return Colors.green;
      case 'Entregado':
        return Colors.teal;
      case 'Rechazado':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Future<void> _avanzar(WidgetRef ref, String nuevoEstado) async {
    await ref.read(donationRepositoryProvider).cambiarEstadoConNotif(
          donacionId: d.id,
          nuevoEstado: nuevoEstado,
          cambiadoPor: ref.read(currentUserProvider).value?.uid ?? '',
          uidDonante: d.uid,
          nombreJuguete: d.nombre,
        );
    ref.invalidate(allDonationsProvider);
  }

  Future<void> _rechazar(WidgetRef ref, BuildContext context) async {
    final ctrl = TextEditingController();
    final motivo = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rechazar donación'),
        content: TextField(
            controller: ctrl,
            maxLines: 3,
            decoration:
                const InputDecoration(labelText: 'Motivo del rechazo')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: const Text('Rechazar',
                  style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (motivo == null) return;
    await ref.read(donationRepositoryProvider).cambiarEstadoConNotif(
          donacionId: d.id,
          nuevoEstado: 'Rechazado',
          cambiadoPor: ref.read(currentUserProvider).value?.uid ?? '',
          uidDonante: d.uid,
          nombreJuguete: d.nombre,
          motivo: motivo,
        );
    ref.invalidate(allDonationsProvider);
  }
}
