// (modificado) Formulario de punto con sugerencias de dirección, horarios desplegables y días con checkboxes.
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/location_utils.dart';
import '../../../data/models/app_models.dart';
import '../../../data/services/geocoding_service.dart';
import '../../../state/auth_providers.dart';
import '../../../state/data_providers.dart';

class PuntoFormScreen extends ConsumerStatefulWidget {
  final String puntoId;
  const PuntoFormScreen({super.key, required this.puntoId});
  @override
  ConsumerState<PuntoFormScreen> createState() => _PuntoFormScreenState();
}

class _PuntoFormScreenState extends ConsumerState<PuntoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _direccionCtrl = TextEditingController();
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();

  String? _horaInicio;
  String? _horaFin;
  final Set<String> _diasSel = {};
  static const List<String> _dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

  List<GeoResult> _sugerencias = [];
  bool _buscando = false;
  bool _isLoading = false;
  bool _cargando = false;
  Timer? _debounce;

  bool get esNuevo => widget.puntoId == 'new';

  @override
  void initState() {
    super.initState();
    if (!esNuevo) _cargar();
  }

  Future<void> _cargar() async {
    setState(() => _cargando = true);
    try {
      final puntos = await ref.read(puntoRecojoRepositoryProvider).obtenerTodosPuntos();
      final p = puntos.firstWhere((x) => x.id == widget.puntoId);
      setState(() {
        _nombreCtrl.text = p.nombre;
        _direccionCtrl.text = p.direccion;
        _latCtrl.text = p.latitud.toStringAsFixed(7);
        _lngCtrl.text = p.longitud.toStringAsFixed(7);
        _horaInicio = p.horaInicio.isNotEmpty ? p.horaInicio : '08:00';
        _horaFin = p.horaFin.isNotEmpty ? p.horaFin : '18:00';
        _diasSel.addAll(p.dias);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error al cargar: $e')));
      }
    }
    if (mounted) setState(() => _cargando = false);
  }

  // (nuevo) Búsqueda con debounce de 500ms para no saturar Nominatim.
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

  List<String> get _horas {
    final l = <String>[];
    for (int h = 0; h < 24; h++) {
      l.add('${h.toString().padLeft(2, '0')}:00');
      l.add('${h.toString().padLeft(2, '0')}:30');
    }
    return l;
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

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_latCtrl.text.isEmpty || _lngCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Faltan coordenadas')));
      return;
    }
    setState(() => _isLoading = true);
    final uid = ref.read(currentUserProvider).value?.uid ?? '';
    final punto = PuntoEntregaModel(
      id: esNuevo ? const Uuid().v4() : widget.puntoId,
      nombre: _nombreCtrl.text.trim(),
      direccion: _direccionCtrl.text.trim(),
      horario: '${_horaInicio ?? "08:00"} a ${_horaFin ?? "18:00"}',
      dias: _diasSel.toList(),
      horaInicio: _horaInicio ?? '08:00',
      horaFin: _horaFin ?? '18:00',
      latitud: double.parse(_latCtrl.text),
      longitud: double.parse(_lngCtrl.text),
      activo: true,
      creadoPor: uid,
    );
    try {
      if (esNuevo) {
        await ref.read(puntoRecojoRepositoryProvider).crearPunto(punto);
      } else {
        await ref.read(puntoRecojoRepositoryProvider).actualizarPunto(punto);
      }
      ref.invalidate(allDeliveryPointsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(esNuevo ? 'Punto creado ✅' : 'Punto actualizado ✅')));
      context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _eliminar() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Eliminar punto'),
        content: Text('¿Eliminar "${_nombreCtrl.text}"?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Eliminar', style: TextStyle(color: Colors.red))),
        ],
      ),
    );
    if (ok == true) {
      await ref.read(puntoRecojoRepositoryProvider).eliminarPunto(widget.puntoId);
      ref.invalidate(allDeliveryPointsProvider);
      if (mounted) context.pop();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _nombreCtrl.dispose();
    _direccionCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    return Scaffold(
      appBar: AppBar(
        title: Text(esNuevo ? 'Nuevo punto de recojo' : 'Editar punto'),
        actions: [if (!esNuevo) IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: _eliminar)],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TextFormField(
              controller: _nombreCtrl,
              decoration: const InputDecoration(labelText: 'Nombre del punto *', prefixIcon: Icon(Icons.label_outline)),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null,
            ),
            const SizedBox(height: 20),

            // (modificado) Dirección con sugerencias visibles.
            TextFormField(
              controller: _direccionCtrl,
              decoration: InputDecoration(
                labelText: 'Dirección *',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _buscando ? const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))) : null,
                helperText: 'Escribe para ver sugerencias',
              ),
              onChanged: _onDireccionChanged,
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null,
            ),
            if (_sugerencias.isNotEmpty)
              Card(
                margin: const EdgeInsets.only(top: 4),
                child: Column(
                  children: _sugerencias.map((s) => ListTile(
                    dense: true,
                    leading: const Icon(Icons.place, size: 18),
                    title: Text(s.displayName, style: const TextStyle(fontSize: 12)),
                    onTap: () {
                      setState(() {
                        _direccionCtrl.text = s.displayName;
                        _latCtrl.text = s.latitud.toStringAsFixed(7);
                        _lngCtrl.text = s.longitud.toStringAsFixed(7);
                        _sugerencias = [];
                      });
                    },
                  )).toList(),
                ),
              ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(child: TextFormField(controller: _latCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Latitud *'))),
                const SizedBox(width: 8),
                Expanded(child: TextFormField(controller: _lngCtrl, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Longitud *'))),
                IconButton(icon: const Icon(Icons.gps_fixed), onPressed: _usarGps),
              ],
            ),
            const SizedBox(height: 20),

            // (modificado) Horarios como lista desplegable.
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _horaInicio,
                    decoration: const InputDecoration(labelText: 'Hora inicio *'),
                    items: _horas.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                    onChanged: (v) => setState(() => _horaInicio = v),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _horaFin,
                    decoration: const InputDecoration(labelText: 'Hora fin *'),
                    items: _horas.map((h) => DropdownMenuItem(value: h, child: Text(h))).toList(),
                    onChanged: (v) => setState(() => _horaFin = v),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // (modificado) Días como checkboxes.
            const Text('Días de atención *', style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: _dias.map((d) => FilterChip(
                label: Text(d),
                selected: _diasSel.contains(d),
                onSelected: (sel) {
                  setState(() {
                    if (sel) { _diasSel.add(d); } else { _diasSel.remove(d); }
                  });
                },
              )).toList(),
            ),
            const SizedBox(height: 32),

            FilledButton.icon(
              onPressed: _isLoading ? null : _guardar,
              icon: _isLoading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)) : const Icon(Icons.save),
              label: Text(esNuevo ? 'Crear punto' : 'Guardar cambios'),
            ),
          ],
        ),
      ),
    );
  }
}
