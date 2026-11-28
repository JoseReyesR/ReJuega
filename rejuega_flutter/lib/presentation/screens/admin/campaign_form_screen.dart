// (nuevo) Formulario crear/editar campaña.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';
import '../../../data/models/app_models.dart';
import '../../../state/auth_providers.dart';
import '../../../state/campaign_providers.dart';
import '../../../state/data_providers.dart';

class CampaignFormScreen extends ConsumerStatefulWidget {
  final String campaignId;
  final String campaignTitulo;
  const CampaignFormScreen({super.key, required this.campaignId, required this.campaignTitulo});

  @override
  ConsumerState<CampaignFormScreen> createState() => _CampaignFormScreenState();
}

class _CampaignFormScreenState extends ConsumerState<CampaignFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _tituloCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _imagenCtrl = TextEditingController();
  DateTime? _fechaInicio;
  DateTime? _fechaFin;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.campaignId != 'new') {
      WidgetsBinding.instance.addPostFrameCallback((_) => _cargar());
    }
  }

  Future<void> _cargar() async {
    try {
      final c = await ref.read(campaignRepositoryProvider).obtenerPorId(widget.campaignId);
      setState(() {
        _tituloCtrl.text = c.titulo;
        _descCtrl.text = c.descripcion;
        _imagenCtrl.text = c.imagenUrl;
        _fechaInicio = DateTime.tryParse(c.fechaInicio);
        _fechaFin = DateTime.tryParse(c.fechaFin);
      });
    } catch (_) {}
  }

  Future<void> _guardar() async {
    if (!_formKey.currentState!.validate()) return;
    if (_fechaInicio == null || _fechaFin == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Selecciona ambas fechas')));
      return;
    }
    setState(() => _isLoading = true);
    final uid = ref.read(currentUserProvider).value?.uid ?? '';
    final nueva = CampaignModel(
      id: widget.campaignId == 'new' ? const Uuid().v4() : widget.campaignId,
      titulo: _tituloCtrl.text.trim(),
      descripcion: _descCtrl.text.trim(),
      fechaInicio: _fechaInicio!.toIso8601String().substring(0, 10),
      fechaFin: _fechaFin!.toIso8601String().substring(0, 10),
      estado: 'Activa',
      imagenUrl: _imagenCtrl.text.trim(),
      creadoPor: uid,
      fechaCreacion: DateTime.now().millisecondsSinceEpoch,
    );
    try {
      if (widget.campaignId == 'new') {
        await ref.read(campaignRepositoryProvider).crearCampaign(nueva);
      } else {
        await ref.read(campaignRepositoryProvider).actualizarCampaign(nueva);
      }
      ref.invalidate(campaignsProvider);
      if (!mounted) return;
      context.pop();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.campaignId == 'new' ? 'Campaña creada ✅' : 'Campaña actualizada ✅')),
      );
    } catch (e) {
      setState(() => _isLoading = false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _pickFecha(bool inicio) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null) {
      setState(() {
        if (inicio) _fechaInicio = picked; else _fechaFin = picked;
      });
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
      appBar: AppBar(title: Text(esNuevo ? 'Nueva campaña' : 'Editar campaña')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _tituloCtrl,
              decoration: const InputDecoration(labelText: 'Título'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Obligatorio' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _descCtrl,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Descripción'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _imagenCtrl,
              decoration: const InputDecoration(labelText: 'URL de imagen'),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickFecha(true),
                    icon: const Icon(Icons.calendar_today),
                    label: Text(_fechaInicio == null
                        ? 'Fecha inicio'
                        : _fechaInicio!.toIso8601String().substring(0, 10)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pickFecha(false),
                    icon: const Icon(Icons.calendar_today),
                    label: Text(_fechaFin == null
                        ? 'Fecha fin'
                        : _fechaFin!.toIso8601String().substring(0, 10)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _isLoading ? null : _guardar,
              child: _isLoading
                  ? const SizedBox(width: 20, height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
  }
}
