// (nuevo) Pantalla completa de crear/editar punto de recojo.
// (nuevo) Equivalente a PuntoEntregaFormScreen.kt de Kotlin.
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
  final String puntoId; // 'new' o el id real
  const PuntoFormScreen({super.key, required this.puntoId});

  @override
  ConsumerState<PuntoFormScreen> createState() => _PuntoFormScreenState();
}

class _PuntoFormScreenState extends ConsumerState<PuntoFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _direccionCtrl = TextEditingController();
  final _horarioCtrl = TextEditingController();
  final _diasCtrl = TextEditingController(text: 'Lun, Mar, Mié, Jue, Vie');
  final _horaInicioCtrl = TextEditingController(text: '08:00');
  final _horaFinCtrl = TextEditingController(text: '18:00');
  final _latCtrl = TextEditingController();
  final _lngCtrl = TextEditingController();

  List<GeoResult> _sugerencias = [];
  bool _isLoading = false;
  bool _cargando = false;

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
        _horarioCtrl.text = p.horario;
        _diasCtrl.text = p.dias.join(', ');
        _horaInicioCtrl.text = p.horaInicio;
        _horaFinCtrl.text = p.horaFin;
        _latCtrl.text = p.latitud.toStringAsFixed(7);
        _lngCtrl.text = p.longitud.toStringAsFixed(7);
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al cargar: $e')),
        );
      }
    }
    if (mounted) setState(() => _cargando = false);
  }

  // (nuevo) Búsqueda de dirección con autocompletado.
  Future<void> _buscarDireccion(String query) async {
    if (query.trim().length < 3) {
      setState(() => _sugerencias = []);
      return;
    }
    final resultados = await GeocodingService.buscarDireccion(query);
    if (mounted) setState(() => _sugerencias = resultados);
  }

  // (nuevo) Usar GPS actual.
  Future<void> _usarGps() async {
    final pos = await LocationUtils.obtenerUbicacionActual();
    if (pos != null) {
      setState(() {
        _latCtrl.text = pos.latitude.toStringAsFixed(7);
        _lngCtrl.text = pos.longitude.toStringAsFixed(7);
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo obtener la ubicación')),
        );
      }
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_latCtrl.text.isEmpty || _lngCtrl.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Latitud y longitud son obligatorias')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final uid = ref.read(currentUserProvider).value?.uid ?? '';

    final punto = PuntoEntregaModel(
      id: esNuevo ? const Uuid().v4() : widget.puntoId,
      nombre: _nombreCtrl.text.trim(),
      direccion: _direccionCtrl.text.trim(),
      horario: _horarioCtrl.text.trim(),
      dias: _diasCtrl.text.split(',').map((e) => e.trim()).toList(),
      horaInicio: _horaInicioCtrl.text.trim(),
      horaFin: _horaFinCtrl.text.trim(),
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
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(esNuevo ? 'Punto creado ✅' : 'Punto actualizado ✅')),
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
        title: const Text('Eliminar punto'),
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
        await ref.read(puntoRecojoRepositoryProvider).eliminarPunto(widget.puntoId);
        ref.invalidate(allDeliveryPointsProvider);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Punto eliminado ✅')),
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
    _nombreCtrl.dispose();
    _direccionCtrl.dispose();
    _horarioCtrl.dispose();
    _diasCtrl.dispose();
    _horaInicioCtrl.dispose();
    _horaFinCtrl.dispose();
    _latCtrl.dispose();
    _lngCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_cargando) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(esNuevo ? 'Nuevo punto de recojo' : 'Editar punto'),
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
            // (nuevo) Nombre.
            TextFormField(
              controller: _nombreCtrl,
              decoration: const InputDecoration(
                labelText: 'Nombre del punto *',
                prefixIcon: Icon(Icons.label_outline),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Obligatorio' : null,
            ),
            const SizedBox(height: 20),

            // (nuevo) Dirección con autocompletado.
            TextFormField(
              controller: _direccionCtrl,
              decoration: const InputDecoration(
                labelText: 'Dirección *',
                prefixIcon: Icon(Icons.search),
                helperText: 'Escribe al menos 3 letras para buscar',
              ),
              onChanged: _buscarDireccion,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Obligatorio' : null,
            ),

            // (nuevo) Lista de sugerencias.
            if (_sugerencias.isNotEmpty)
              Container(
                margin: const EdgeInsets.only(top: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: _sugerencias.map((s) => ListTile(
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
                  )).toList(),
                ),
              ),
            const SizedBox(height: 20),

            // (nuevo) Coordenadas con GPS.
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _latCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Latitud *',
                      prefixIcon: Icon(Icons.location_on),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextFormField(
                    controller: _lngCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Longitud *',
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.gps_fixed),
                  tooltip: 'Usar GPS actual',
                  onPressed: _usarGps,
                ),
              ],
            ),
            const SizedBox(height: 20),

            // (nuevo) Horario.
            TextFormField(
              controller: _horarioCtrl,
              decoration: const InputDecoration(
                labelText: 'Horario',
                hintText: 'Lun-Vie 08:00 a 18:00',
                prefixIcon: Icon(Icons.access_time),
              ),
            ),
            const SizedBox(height: 20),

            // (nuevo) Días.
            TextFormField(
              controller: _diasCtrl,
              decoration: const InputDecoration(
                labelText: 'Días de atención',
                hintText: 'Lun, Mar, Mié, Jue, Vie',
                prefixIcon: Icon(Icons.calendar_month),
              ),
            ),
            const SizedBox(height: 20),

            // (nuevo) Hora inicio/fin.
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _horaInicioCtrl,
                    decoration: const InputDecoration(labelText: 'Hora inicio'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _horaFinCtrl,
                    decoration: const InputDecoration(labelText: 'Hora fin'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),

            // (nuevo) Botón guardar.
            FilledButton.icon(
              onPressed: _isLoading ? null : _guardar,
              icon: _isLoading
                  ? const SizedBox(
                      width: 18, height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save),
              label: Text(esNuevo ? 'Crear punto' : 'Guardar cambios'),
            ),
          ],
        ),
      ),
    );
  }
}
