// (nuevo) Lista de puntos de recojo fijos con acciones.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/location_utils.dart';
import '../../../data/models/app_models.dart';
import '../../../state/auth_providers.dart';
import '../../../state/data_providers.dart';

class DeliveryPointsAdminScreen extends ConsumerWidget {
  const DeliveryPointsAdminScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final puntosAsync = ref.watch(allDeliveryPointsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Puntos de Recojo')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _mostrarForm(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Nuevo'),
      ),
      body: puntosAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (lista) {
          if (lista.isEmpty) return const Center(child: Text('No hay puntos.'));
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(allDeliveryPointsProvider),
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: lista.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (ctx, i) {
                final p = lista[i];
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.place),
                    title: Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${p.direccion}\n${p.horario}'),
                    isThreeLine: true,
                    trailing: Icon(p.activo ? Icons.check_circle : Icons.cancel,
                        color: p.activo ? Colors.green : Colors.red),
                    onTap: () => _mostrarForm(context, ref, p),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Future<void> _mostrarForm(BuildContext context, WidgetRef ref, [PuntoEntregaModel? p]) async {
    final nombreCtrl = TextEditingController(text: p?.nombre ?? '');
    final direccionCtrl = TextEditingController(text: p?.direccion ?? '');
    final horarioCtrl = TextEditingController(text: p?.horario ?? '');
    final latCtrl = TextEditingController(text: p?.latitud.toString() ?? '-8.11');
    final lngCtrl = TextEditingController(text: p?.longitud.toString() ?? '-79.03');

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(p == null ? 'Nuevo punto de recojo' : 'Editar punto'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nombreCtrl, decoration: const InputDecoration(labelText: 'Nombre')),
              TextField(controller: direccionCtrl, decoration: const InputDecoration(labelText: 'Dirección')),
              TextField(controller: horarioCtrl, decoration: const InputDecoration(labelText: 'Horario')),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                        controller: latCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Latitud')),
                  ),
                  IconButton(
                    icon: const Icon(Icons.my_location),
                    tooltip: 'Ubicación actual',
                    onPressed: () async {
                      final pos = await LocationUtils.obtenerUbicacionActual();
                      if (pos != null) {
                        latCtrl.text = pos.latitude.toStringAsFixed(7);
                        lngCtrl.text = pos.longitude.toStringAsFixed(7);
                      } else {
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(content: Text('No se pudo obtener la ubicación. Activa el GPS.')),
                          );
                        }
                      }
                    },
                  ),
                ],
              ),
              TextField(
                  controller: lngCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Longitud')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, {
              'nombre': nombreCtrl.text,
              'direccion': direccionCtrl.text,
              'horario': horarioCtrl.text,
              'lat': double.tryParse(latCtrl.text) ?? 0,
              'lng': double.tryParse(lngCtrl.text) ?? 0,
            }),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (resultado == null) return;

    final uid = ref.read(currentUserProvider).value?.uid ?? '';
    final punto = PuntoEntregaModel(
      id: p?.id ?? const Uuid().v4(),
      nombre: resultado['nombre'],
      direccion: resultado['direccion'],
      horario: resultado['horario'],
      dias: const ['Lun', 'Mar', 'Mié', 'Jue', 'Vie'],
      horaInicio: '08:00',
      horaFin: '18:00',
      latitud: resultado['lat'],
      longitud: resultado['lng'],
      activo: true,
      creadoPor: uid,
    );

    try {
      if (p == null) {
        await ref.read(puntoRecojoRepositoryProvider).crearPunto(punto);
      } else {
        await ref.read(puntoRecojoRepositoryProvider).actualizarPunto(punto);
      }
      ref.invalidate(allDeliveryPointsProvider);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(p == null ? 'Punto creado ✅' : 'Punto actualizado ✅')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    }
  }
}
