// (modificado) Pantalla de crear/editar evento con sugerencias de dirección debounceadas y pickers.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/location_utils.dart';
import '../../../data/models/app_models.dart';
import '../../../data/services/geocoding_service.dart';
import '../../../state/auth_providers.dart';
import '../../../state/campaign_providers.dart';
import '../../../state/data_providers.dart';

class EventoFormScreen extends ConsumerStatefulWidget {
  final String eventoId;
  const EventoFormScreen({super.key, required this.eventoId});

  @override
  ConsumerState<EventoFormScreen> createState() => _EventoFormScreenState();
}

class _EventoFormScreenState extends ConsumerState<EventoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _lugarCtrl = TextEditingController();
  final _direccionCtrl = TextEditingController();
  final _fechaCtrl = TextEditingController();
  final _horaCtrl = TextEditingController(text: '10:00');
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();

  String? _campaignId;
  List<GeoResult> _sugerencias = [];
  bool _buscando = false;
  bool _isLoading = false;
  bool _cargando = false;
  Timer? _debounce;

  bool get esNuevo => widget.eventoId == 'new';

  @override
  void initState() {
    super.initState();
    if (!esNuevo) _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    try {
      final eventos = await ref.read(puntoRecojoRepositoryProvider).obtenerTodosEventos();
      final e = eventos.firstWhere((x) => x.id == widget.eventoId);
      setState(() {
        _campaignId = e.campaignId;
        _nombreCtrl.text = e.nombre;
        _lugarCtrl.text = e.lugar;
        _direccionCtrl.text = e.direccion;
        _fechaCtrl.text = e.fecha;
        _horaCtrl.text = e.hora;
        _latCtrl.text = e.latitud.toStringAsFixed(7);
        _lngCtrl.text = e.longitud.toStringAsFixed(7);
      });
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar: $err')),
        );
      }
    }
    if (mounted) setState(() => _cargando = false);
  }

  void _onDireccionChanged(String value) {
    _debounce?.cancel();
    if (value.trim().length < 3) {
      setState(() => _sugerencias = []);
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      setState(() => _buscando = true);
      final res = await GeocodingService.buscarDireccion(value);
      if (mounted) {
        setState(() {
          _sugerencias = res;
          _buscando = false;
        });
      }
    });
  }

  Future<void> _usarGps() async {
    final pos = await LocationUtils.obtenerUbicacionActual();
    if (pos != null) {
      setState(() {
        _latCtrl.text = pos.latitude.toStringAsFixed(7);
        _lngCtrl.text = pos.longitude.toStringAsFixed(7);
      });
    }
  }

  Future<void> _seleccionarFecha() async {
    final inicial = DateTime.tryParse(_fechaCtrl.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        _fechaCtrl.text = picked.toIso8601String().substring(0, 10);
      });
    }
  }

  Future<void> _seleccionarHora() async {
    final partes = _horaCtrl.text.split(':');
    final inicial = TimeOfDay(
      hour: int.tryParse(partes[0]) ?? 10,
      minute: int.tryParse(partes.length > 1 ? partes[1] : '0') ?? 0,
    );
    final picked = await showTimePicker(context: context, initialTime: inicial);
    if (picked != null) {
      setState(() {
        _horaCtrl.text =
            '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_campaignId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona una campaña')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final uid = ref.read(currentUserProvider).value?.uid ?? '';

    final evento = PickupEventModel(
      id: esNuevo ? const Uuid().v4() : widget.eventoId,
      campaignId: _campaignId!,
      nombre: _nombreCtrl.text.trim(),
      lugar: _lugarCtrl.text.trim(),
      direccion: _direccionCtrl.text.trim(),
      fecha: _fechaCtrl.text,
      hora: _horaCtrl.text,
      latitud: double.tryParse(_latCtrl.text) ?? 0,
      longitud: double.tryParse(_lngCtrl.text) ?? 0,
      activo: true,
      creadoPor: uid,
    );

    try {
      if (esNuevo) {
        await ref.read(puntoRecojoRepositoryProvider).crearEvento(evento);
      } else {
        await ref.read(puntoRecojoRepositoryProvider).actualizarEvento(evento);
      }
      ref.invalidate(allPickupEventsProvider);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(esNuevo ? 'Evento creado ✅' : 'Evento actualizado ✅')),
      );
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _eliminar() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar evento'),
        content: Text('¿Seguro que deseas eliminar "${_nombreCtrl.text}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmar == true) {
      try {
        await ref.read(puntoRecojoRepositoryProvider).eliminarEvento(widget.eventoId);
        ref.invalidate(allPickupEventsProvider);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Evento eliminado ✅')),
          );
          context.pop();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _nombreCtrl.dispose();
    _lugarCtrl.dispose();
    _direccionCtrl.dispose();
    _fechaCtrl.dispose();
    _horaCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final campanasAsync = ref.watch(campaignsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(esNuevo ? 'Nuevo evento de recojo' : 'Editar evento'),
        actions: [
          if (!esNuevo)
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red),
              onPressed: _eliminar,
            ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            // Campaña.
            campanasAsync.when(
              loading: () => const LinearProgressIndicator(),
              error: (e, _) => Text('Error campañas: $e'),
              data: (resultado) => DropdownButtonFormField<String>(
                value: _campaignId,
                decoration: const InputDecoration(
                  labelText: 'Campaña *',
                  prefixIcon: Icon(Icons.campaign),
                ),
                items: resultado.data
                    .map((c) => DropdownMenuItem(
                          value: c.id,
                          child: Text(c.titulo, overflow: TextOverflow.ellipsis),
                        ))
                    .toList(),
                onChanged: (v) => setState(() => _campaignId = v),
              ),
            ),
            const SizedBox(height: 20),

            TextFormField(
              controller: _nombreCtrl,
              decoration: const InputDecoration(
                labelText: 'Nombre del evento *',
                prefixIcon: Icon(Icons.event),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Obligatorio' : null,
            ),
            const SizedBox(height: 20),

            TextFormField(
              controller: _lugarCtrl,
              decoration: const InputDecoration(
                labelText: 'Lugar',
                prefixIcon: Icon(Icons.location_city),
              ),
            ),
            const SizedBox(height: 20),

            // Dirección con autocompletado y debounce.
            TextFormField(
              controller: _direccionCtrl,
              decoration: InputDecoration(
                labelText: 'Dirección',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _buscando
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : null,
                helperText: 'Escribe para ver sugerencias',
              ),
              onChanged: _onDireccionChanged,
            ),

            if (_sugerencias.isNotEmpty)
              Card(
                margin: const EdgeInsets.only(top: 4),
                child: Column(
                  children: _sugerencias
                      .map((s) => ListTile(
                            dense: true,
                            leading: const Icon(Icons.place, size: 18),
                            title: Text(s.displayName,
                                style: const TextStyle(fontSize: 12)),
                            onTap: () {
                              setState(() {
                                _direccionCtrl.text = s.displayName;
                                _latCtrl.text = s.latitud.toStringAsFixed(7);
                                _lngCtrl.text = s.longitud.toStringAsFixed(7);
                                _sugerencias = [];
                              });
                            },
                          ))
                      .toList(),
                ),
              ),
            const SizedBox(height: 20),

            // Coordenadas.
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _latCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Latitud *'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _lngCtrl,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Longitud *'),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.gps_fixed),
                  onPressed: _usarGps,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Fecha y hora.
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _fechaCtrl,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Fecha *',
                      prefixIcon: Icon(Icons.calendar_today),
                    ),
                    onTap: _seleccionarFecha,
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Obligatoria' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _horaCtrl,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: 'Hora *',
                      prefixIcon: Icon(Icons.access_time),
                    ),
                    onTap: _seleccionarHora,
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Obligatoria' : null,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            FilledButton.icon(
              onPressed: _isLoading ? null : _guardar,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save),
              label: Text(esNuevo ? 'Crear evento' : 'Guardar cambios'),
            ),
          ],
        ),
      ),
    );
  }
}
