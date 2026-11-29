// (nuevo) Lista de eventos de recojo con crear, editar y eliminar.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/date_utils.dart';
import '../../../core/utils/location_utils.dart';
import '../../../data/models/app_models.dart';
import '../../../data/services/geocoding_service.dart';
import '../../../state/auth_providers.dart';
import '../../../state/campaign_providers.dart';
import '../../../state/data_providers.dart';

class PickupEventsAdminScreen extends ConsumerStatefulWidget {
  const PickupEventsAdminScreen({super.key});

  @override
  ConsumerState<PickupEventsAdminScreen> createState() =>
      _PickupEventsAdminScreenState();
}

class _PickupEventsAdminScreenState
    extends ConsumerState<PickupEventsAdminScreen> {
  String? _selectedCampaignId;

  @override
  Widget build(BuildContext context) {
    final campanasAsync = ref.watch(campaignsProvider);
    final eventosAsync = ref.watch(allPickupEventsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Eventos de Recojo')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(context, ref, null),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: Column(
        children: [
          // (nuevo) Filtro por campaña.
          campanasAsync.when(
            loading: () => const LinearProgressIndicator(),
            error: (_, __) => const SizedBox.shrink(),
            data: (resultado) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: DropdownButtonFormField<String>(
                  value: _selectedCampaignId,
                  decoration: const InputDecoration(
                    labelText: 'Filtrar por campaña',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    const DropdownMenuItem(
                        value: null, child: Text('Todas')),
                    ...resultado.data.map((c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.titulo,
                              overflow: TextOverflow.ellipsis),
                        )),
                  ],
                  onChanged: (v) {
                    setState(() => _selectedCampaignId = v);
                  },
                ),
              );
            },
          ),

          Expanded(
            child: eventosAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text('Error: $e')),
              data: (lista) {
                final filtradas = _selectedCampaignId == null
                    ? lista
                    : lista.where((e) => e.campaignId == _selectedCampaignId).toList();

                if (filtradas.isEmpty) {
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
                  onRefresh: () async =>
                      ref.invalidate(allPickupEventsProvider),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtradas.length,
                    itemBuilder: (ctx, i) {
                      final e = filtradas[i];
                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            backgroundColor: Colors.blue,
                            child: Icon(Icons.event, color: Colors.white),
                          ),
                          title: Text(e.nombre,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(e.lugar),
                              Text(
                                '${AppDateUtils.fechaVisible(e.fecha)} a las ${e.hora}',
                                style:
                                    Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                          isThreeLine: true,
                          onTap: () => _abrirFormulario(context, ref, e),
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

  Future<void> _abrirFormulario(
      BuildContext context, WidgetRef ref, PickupEventModel? evento) async {
    final esNuevo = evento == null;
    final uid = ref.read(currentUserProvider).value?.uid ?? '';
    final campanas = ref.read(campaignsProvider).value?.data ?? [];

    final nombreCtrl = TextEditingController(text: evento?.nombre ?? '');
    final lugarCtrl = TextEditingController(text: evento?.lugar ?? '');
    final direccionCtrl =
        TextEditingController(text: evento?.direccion ?? '');
    final fechaCtrl = TextEditingController(
        text: evento?.fecha ?? DateTime.now().toIso8601String().substring(0, 10));
    final horaCtrl = TextEditingController(text: evento?.hora ?? '10:00');
    final latCtrl = TextEditingController(
        text: evento?.latitud.toStringAsFixed(7) ?? '');
    final lngCtrl = TextEditingController(
        text: evento?.longitud.toStringAsFixed(7) ?? '');

    String? campaignIdSelected = evento?.campaignId;
    bool isLoading = false;
    List<GeoResult> sugerencias = [];

    await showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(esNuevo ? 'Nuevo evento de recojo' : 'Editar evento'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: campaignIdSelected,
                    decoration: const InputDecoration(labelText: 'Campaña *'),
                    items: campanas
                        .map((c) => DropdownMenuItem(
                              value: c.id,
                              child: Text(c.titulo,
                                  overflow: TextOverflow.ellipsis),
                            ))
                        .toList(),
                    onChanged: (v) =>
                        setDialogState(() => campaignIdSelected = v),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nombreCtrl,
                    decoration: const InputDecoration(labelText: 'Nombre *'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: lugarCtrl,
                    decoration: const InputDecoration(labelText: 'Lugar'),
                  ),
                  const SizedBox(height: 12),

                  // (nuevo) Búsqueda de dirección con autocompletado.
                  TextField(
                    controller: direccionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Dirección',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (v) async {
                      if (v.length < 3) {
                        setDialogState(() => sugerencias = []);
                        return;
                      }
                      final resultados =
                          await GeocodingService.buscarDireccion(v);
                      setDialogState(() => sugerencias = resultados);
                    },
                  ),
                  if (sugerencias.isNotEmpty)
                    Container(
                      constraints: const BoxConstraints(maxHeight: 120),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: sugerencias.length,
                        itemBuilder: (ctx, i) {
                          final s = sugerencias[i];
                          return ListTile(
                            dense: true,
                            title: Text(s.displayName,
                                style: const TextStyle(fontSize: 12)),
                            onTap: () {
                              setDialogState(() {
                                direccionCtrl.text = s.displayName;
                                latCtrl.text =
                                    s.latitud.toStringAsFixed(7);
                                lngCtrl.text =
                                    s.longitud.toStringAsFixed(7);
                                sugerencias = [];
                              });
                            },
                          );
                        },
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: latCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Latitud *',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: lngCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Longitud *',
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.gps_fixed),
                        onPressed: () async {
                          final pos =
                              await LocationUtils.obtenerUbicacionActual();
                          if (pos != null) {
                            setDialogState(() {
                              latCtrl.text =
                                  pos.latitude.toStringAsFixed(7);
                              lngCtrl.text =
                                  pos.longitude.toStringAsFixed(7);
                            });
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: fechaCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Fecha *',
                            hintText: 'YYYY-MM-DD',
                          ),
                          onTap: () async {
                            final picked = await showDatePicker(
                              context: ctx,
                              initialDate: DateTime.now(),
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2030),
                            );
                            if (picked != null) {
                              setDialogState(() {
                                fechaCtrl.text = picked
                                    .toIso8601String()
                                    .substring(0, 10);
                              });
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: horaCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Hora *',
                            hintText: 'HH:MM',
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          actions: [
            if (!esNuevo)
              TextButton.icon(
                onPressed: () async {
                  final eActual = evento!;
                  Navigator.pop(dialogCtx);
                  final confirmar = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Eliminar evento'),
                      content: Text(
                          '¿Seguro que deseas eliminar "${eActual.nombre}"?'),
                      actions: [
                        TextButton(
                            onPressed: () =>
                                Navigator.pop(context, false),
                            child: const Text('Cancelar')),
                        TextButton(
                            onPressed: () =>
                                Navigator.pop(context, true),
                            child: const Text('Eliminar',
                                style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  );
                  if (confirmar == true) {
                    await ref
                        .read(puntoRecojoRepositoryProvider)
                        .eliminarEvento(eActual.id);
                    ref.invalidate(allPickupEventsProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('Evento eliminado ✅')),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.delete, color: Colors.red),
                label: const Text('Eliminar',
                    style: TextStyle(color: Colors.red)),
              ),
            TextButton(
                onPressed: () => Navigator.pop(dialogCtx),
                child: const Text('Cancelar')),
            FilledButton(
              onPressed: isLoading
                  ? null
                  : () async {
                      if (campaignIdSelected == null ||
                          nombreCtrl.text.trim().isEmpty ||
                          fechaCtrl.text.trim().isEmpty ||
                          horaCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Completa campaña, nombre, fecha y hora')),
                        );
                        return;
                      }

                      setDialogState(() => isLoading = true);

                      final eActual = evento;
                      final eventoModel = PickupEventModel(
                        id: esNuevo ? const Uuid().v4() : eActual!.id,
                        campaignId: campaignIdSelected!,
                        nombre: nombreCtrl.text.trim(),
                        lugar: lugarCtrl.text.trim(),
                        direccion: direccionCtrl.text.trim(),
                        fecha: fechaCtrl.text.trim(),
                        hora: horaCtrl.text.trim(),
                        latitud: double.tryParse(latCtrl.text) ?? 0,
                        longitud: double.tryParse(lngCtrl.text) ?? 0,
                        activo: true,
                        creadoPor: uid,
                      );

                      try {
                        if (esNuevo) {
                          await ref
                              .read(puntoRecojoRepositoryProvider)
                              .crearEvento(eventoModel);
                        } else {
                          await ref
                              .read(puntoRecojoRepositoryProvider)
                              .actualizarEvento(eventoModel);
                        }
                        ref.invalidate(allPickupEventsProvider);
                        if (context.mounted) {
                          Navigator.pop(dialogCtx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(esNuevo
                                    ? 'Evento creado ✅'
                                    : 'Evento actualizado ✅')),
                          );
                        }
                      } catch (e) {
                        setDialogState(() => isLoading = false);
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          SnackBar(content: Text('Error: $e')),
                        );
                      }
                    },
              child: isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text(esNuevo ? 'Crear' : 'Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
