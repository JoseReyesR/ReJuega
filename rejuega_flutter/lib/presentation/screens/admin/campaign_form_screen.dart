// (corregido) Formulario crear/editar campaña con navegación correcta.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/models/app_models.dart';
import '../../../state/auth_providers.dart';
import '../../../state/campaign_providers.dart';
import '../../../state/data_providers.dart';

class CampaignFormScreen extends ConsumerStatefulWidget {
  final String campaignId;
  final String campaignTitulo;

  const CampaignFormScreen({
    super.key,
    required this.campaignId,
    required this.campaignTitulo,
  });

  @override
  ConsumerState<CampaignFormScreen> createState() => _CampaignFormScreenState();
}

class _CampaignFormScreenState extends ConsumerState<CampaignFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _tituloCtrl;
  late TextEditingController _descCtrl;
  late TextEditingController _imagenCtrl;
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _tituloCtrl = TextEditingController();
    _descCtrl = TextEditingController();
    _imagenCtrl = TextEditingController();

    // (nuevo) Si es edición, cargar los datos.
    if (widget.campaignId != 'new') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _cargarDatos());
    }
  }

  Future<void> _cargarDatos() async {
    try {
      final campana = await ref
          .read(campaignRepositoryProvider)
          .obtenerPorId(widget.campaignId);

      setState(() {
        _tituloCtrl.text = campana.titulo;
        _descCtrl.text = campana.descripcion;
        _imagenCtrl.text = campana.imagenUrl;
        _fechaInicio = DateTime.tryParse(campana.fechaInicio);
        _fechaFin = DateTime.tryParse(campana.fechaFin);
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar campaña: $e')),
      );
    }
  }

  Future<void> _seleccionarFecha({required bool esInicio}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: esInicio
          ? (_fechaInicio ?? DateTime.now())
          : (_fechaFin ?? DateTime.now()),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );

    if (picked != null) {
      setState(() {
        if (esInicio) {
          _fechaInicio = picked;
        } else {
          _fechaFin = picked;
        }
      });
    }
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;

    if (_fechaInicio == null || _fechaFin == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selecciona ambas fechas')),
      );
      return;
    }

    setState(() => _isLoading = true);

    final uid = ref.read(currentUserProvider).value?.uid ?? '';
    final esNuevo = widget.campaignId == 'new';

    try {
      final campana = CampaignModel(
        id: esNuevo ? const Uuid().v4() : widget.campaignId,
        titulo: _tituloCtrl.text.trim(),
        descripcion: _descCtrl.text.trim(),
        fechaInicio: AppDateUtils.dateToIso(_fechaInicio!),
        fechaFin: AppDateUtils.dateToIso(_fechaFin!),
        estado: 'Activa',
        imagenUrl: _imagenCtrl.text.trim(),
        creadoPor: uid,
        fechaCreacion: DateTime.now().millisecondsSinceEpoch,
      );

      if (esNuevo) {
        await ref.read(campaignRepositoryProvider).crearCampaign(campana);
      } else {
        await ref.read(campaignRepositoryProvider).actualizarCampaign(campana);
      }

      ref.invalidate(campaignsProvider);

      // (corregido) Mostrar mensaje ANTES de navegar.
      final mensaje = esNuevo ? 'Campaña creada ✅' : 'Campaña actualizada ✅';

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje)),
      );

      // (corregido) Navegar después de mostrar el mensaje.
      if (!mounted) return;
      context.pop();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _tituloCtrl.dispose();
    _descCtrl.dispose();
    _imagenCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final esNuevo = widget.campaignId == 'new';

    return Scaffold(
      appBar: AppBar(
        title: Text(esNuevo ? 'Nueva Campaña' : 'Editar Campaña'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _tituloCtrl,
              decoration: const InputDecoration(labelText: 'Título *'),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'El título es obligatorio' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descCtrl,
              decoration: const InputDecoration(labelText: 'Descripción'),
              maxLines: 3,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _imagenCtrl,
              decoration: const InputDecoration(
                labelText: 'URL de imagen',
                hintText: 'https://...',
              ),
            ),
            const SizedBox(height: 16),
            // (nuevo) Selector de fecha de inicio.
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today),
              title: Text(
                _fechaInicio == null
                    ? 'Fecha de inicio *'
                    : AppDateUtils.fechaVisible(_fechaInicio!),
              ),
              trailing: const Icon(Icons.edit),
              onTap: () => _seleccionarFecha(esInicio: true),
            ),
            // (nuevo) Selector de fecha de fin.
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today),
              title: Text(
                _fechaFin == null
                    ? 'Fecha de fin *'
                    : AppDateUtils.fechaVisible(_fechaFin!),
              ),
              trailing: const Icon(Icons.edit),
              onTap: () => _seleccionarFecha(esInicio: false),
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isLoading ? null : _guardar,
              child: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(esNuevo ? 'Crear Campaña' : 'Guardar Cambios'),
            ),
          ],
        ),
      ),
    );
  }
}
