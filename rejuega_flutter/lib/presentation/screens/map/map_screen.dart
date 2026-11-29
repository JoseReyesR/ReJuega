// (nuevo) Mapa interactivo con puntos fijos y eventos de recojo.
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/utils/date_utils.dart';
import '../../../state/data_providers.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  final MapController _mapController = MapController();
  final LatLng _center = const LatLng(-8.1116, -79.0288); // Trujillo por defecto
  final double _zoom = 13.0;

  @override
  Widget build(BuildContext context) {
    final puntosAsync = ref.watch(allDeliveryPointsProvider);
    final eventosAsync = ref.watch(pickupEventsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Mapa de Puntos de Recojo')),
      body: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: _center,
          initialZoom: _zoom,
          onTap: (_, __) => setState(() {}), // (nuevo) Para cerrar popups al tocar fuera.
        ),
        children: [
          // (nuevo) Capa de tiles de OpenStreetMap (sin API key).
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'pe.rejuega.app',
          ),

          // (nuevo) Capa de marcadores de puntos fijos.
          puntosAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (puntos) {
              return MarkerLayer(
                markers: puntos
                    .where((p) => p.latitud != 0 && p.longitud != 0)
                    .map((p) => Marker(
                          point: LatLng(p.latitud, p.longitud),
                          width: 40,
                          height: 40,
                          child: GestureDetector(
                            onTap: () => _mostrarPopup(context, p.nombre, p.direccion, p.horario, Icons.place, Colors.green),
                            child: const Icon(Icons.place, color: Colors.green, size: 40),
                          ),
                        ))
                    .toList(),
              );
            },
          ),

          // (nuevo) Capa de marcadores de eventos de recojo.
          eventosAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
            data: (eventos) {
              return MarkerLayer(
                markers: eventos
                    .where((e) => e.latitud != 0 && e.longitud != 0)
                    .map((e) => Marker(
                          point: LatLng(e.latitud, e.longitud),
                          width: 40,
                          height: 40,
                          child: GestureDetector(
                            onTap: () => _mostrarPopup(context, e.nombre, e.direccion, '${AppDateUtils.fechaVisible(e.fecha)} ${e.hora}', Icons.event, Colors.blue),
                            child: const Icon(Icons.event, color: Colors.blue, size: 40),
                          ),
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _mapController.move(_center, _zoom),
        child: const Icon(Icons.my_location),
      ),
    );
  }

  void _mostrarPopup(BuildContext context, String titulo, String detalle, String extra, IconData icon, Color color) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 28),
                  const SizedBox(width: 12),
                  Expanded(child: Text(titulo, style: Theme.of(context).textTheme.titleLarge)),
                ],
              ),
              const SizedBox(height: 12),
              Text(detalle, style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(height: 4),
              Text(extra, style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
