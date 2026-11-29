// (modificado) Puntos de recojo con búsqueda de dirección, editar y eliminar.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/location_utils.dart';
import '../../../data/models/app_models.dart';
import '../../../data/services/geocoding_service.dart';
import '../../../state/auth_providers.dart';
import '../../../state/data_providers.dart';

class DeliveryPointsAdminScreen extends ConsumerStatefulWidget {
  const DeliveryPointsAdminScreen({super.key});

  @override
  ConsumerState<DeliveryPointsAdminScreen> createState() =>
      _DeliveryPointsAdminScreenState();
}

class _DeliveryPointsAdminScreenState
    extends ConsumerState<DeliveryPointsAdminScreen> {
  @override
  Widget build(BuildContext context) {
    final puntosAsync = ref.watch(allDeliveryPointsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Puntos de Recojo')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _abrirFormulario(context, ref, null),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: puntosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text('Error: $e', textAlign: TextAlign.center),
          ),
        ),
        data: (lista) {
          if (lista.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.place, size: 64, color: Colors.grey),
                  SizedBox(height: 8),
                  Text('No hay puntos de recojo aún.'),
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
                      backgroundColor:
                          p.activo ? Colors.green : Colors.grey,
                      child: const Icon(Icons.place,
                          color: Colors.white),
                    ),
                    title: Text(p.nombre,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(p.direccion, maxLines: 2, overflow: TextOverflow.ellipsis),
                        Text(p.horario,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                    isThreeLine: true,
                    trailing: Icon(
                      p.activo ? Icons.check_circle : Icons.cancel,
                      color: p.activo ? Colors.green : Colors.red,
                    ),
                    // (nuevo) Tap para editar.
                    onTap: () => _abrirFormulario(context, ref, p),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  // (nuevo) Formulario completo con búsqueda de dirección.
  Future<void> _abrirFormulario(
      BuildContext context, WidgetRef ref, PuntoEntregaModel? punto) async {
    final esNuevo = punto == null;
    final uid = ref.read(currentUserProvider).value?.uid ?? '';

    final nombreCtrl = TextEditingController(text: punto?.nombre ?? '');
    final direccionCtrl = TextEditingController(text: punto?.direccion ?? '');
    final horarioCtrl = TextEditingController(text: punto?.horario ?? '');
    final diasCtrl = TextEditingController(
        text: punto?.dias.join(', ') ?? 'Lun, Mar, Mié, Jue, Vie');
    final horaInicioCtrl =
        TextEditingController(text: punto?.horaInicio ?? '08:00');
    final horaFinCtrl =
        TextEditingController(text: punto?.horaFin ?? '18:00');
    final latCtrl = TextEditingController(
        text: punto?.latitud.toStringAsFixed(7) ?? '');
    final lngCtrl = TextEditingController(
        text: punto?.longitud.toStringAsFixed(7) ?? '');

    bool isLoading = false;
    List<GeoResult> sugerencias = [];

    await showDialog(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(esNuevo ? 'Nuevo punto de recojo' : 'Editar punto'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nombreCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nombre *',
                      prefixIcon: Icon(Icons.label),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // (nuevo) Campo de dirección con autocompletado.
                  TextField(
                    controller: direccionCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Dirección *',
                      prefixIcon: Icon(Icons.search),
                      suffixIcon: Icon(Icons.my_location),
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

                  // (nuevo) Lista de sugerencias.
                  if (sugerencias.isNotEmpty)
                    Container(
                      constraints: const BoxConstraints(maxHeight: 150),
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
                                latCtrl.text = s.latitud.toStringAsFixed(7);
                                lngCtrl.text = s.longitud.toStringAsFixed(7);
                                sugerencias = [];
                              });
                            },
                          );
                        },
                      ),
                    ),

                  const SizedBox(height: 12),

                  // (nuevo) Botón para usar GPS.
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: latCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Latitud *',
                            prefixIcon: Icon(Icons.location_on),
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
                            prefixIcon: Icon(Icons.location_on),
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
                              latCtrl.text = pos.latitude.toStringAsFixed(7);
                              lngCtrl.text =
                                  pos.longitude.toStringAsFixed(7);
                            });
                          } else {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              const SnackBar(
                                  content:
                                      Text('No se pudo obtener la ubicación')),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: horarioCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Horario',
                      hintText: 'Lun-Vie 08:00 a 18:00',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: diasCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Días',
                      hintText: 'Lun, Mar, Mié, Jue, Vie',
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: horaInicioCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Hora inicio',
                            hintText: '08:00',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: horaFinCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Hora fin',
                            hintText: '18:00',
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
            // (nuevo) Botón eliminar (solo si es edición).
            if (!esNuevo)
              TextButton.icon(
                onPressed: () async {
                  final pActual = punto!;
                  Navigator.pop(dialogCtx);
                  final confirmar = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Eliminar punto'),
                      content: Text(
                          '¿Seguro que deseas eliminar "${pActual.nombre}"?'),
                      actions: [
                        TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('Cancelar')),
                        TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text('Eliminar',
                                style: TextStyle(color: Colors.red))),
                      ],
                    ),
                  );
                  if (confirmar == true) {
                    await ref
                        .read(puntoRecojoRepositoryProvider)
                        .eliminarPunto(pActual.id);
                    ref.invalidate(allDeliveryPointsProvider);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Punto eliminado ✅')),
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
                      if (nombreCtrl.text.trim().isEmpty ||
                          direccionCtrl.text.trim().isEmpty ||
                          latCtrl.text.trim().isEmpty ||
                          lngCtrl.text.trim().isEmpty) {
                        ScaffoldMessenger.of(ctx).showSnackBar(
                          const SnackBar(
                              content: Text(
                                  'Completa nombre, dirección y coordenadas')),
                        );
                        return;
                      }

                      setDialogState(() => isLoading = true);

                      final pActual = punto;
                      final puntoModel = PuntoEntregaModel(
                        id: esNuevo ? const Uuid().v4() : pActual!.id,
                        nombre: nombreCtrl.text.trim(),
                        direccion: direccionCtrl.text.trim(),
                        horario: horarioCtrl.text.trim(),
                        dias: diasCtrl.text
                            .split(',')
                            .map((e) => e.trim())
                            .toList(),
                        horaInicio: horaInicioCtrl.text.trim(),
                        horaFin: horaFinCtrl.text.trim(),
                        latitud: double.tryParse(latCtrl.text) ?? 0,
                        longitud: double.tryParse(lngCtrl.text) ?? 0,
                        activo: true,
                        creadoPor: uid,
                      );

                      try {
                        if (esNuevo) {
                          await ref
                              .read(puntoRecojoRepositoryProvider)
                              .crearPunto(puntoModel);
                        } else {
                          await ref
                              .read(puntoRecojoRepositoryProvider)
                              .actualizarPunto(puntoModel);
                        }
                        ref.invalidate(allDeliveryPointsProvider);
                        if (context.mounted) {
                          Navigator.pop(dialogCtx);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(esNuevo
                                    ? 'Punto creado ✅'
                                    : 'Punto actualizado ✅')),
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
