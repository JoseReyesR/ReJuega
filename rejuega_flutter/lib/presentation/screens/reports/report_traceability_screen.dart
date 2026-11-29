// (nuevo) R2: embudo de estados + tiempos promedio entre transiciones.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/models/app_models.dart';
import '../../../data/services/report_pdf_service.dart';
import '../../../data/services/report_service.dart';
import '../../../state/auth_providers.dart';
import '../../../state/campaign_providers.dart';
import '../../../state/data_providers.dart';
import 'widgets/report_widgets.dart';

class ReportTraceabilityScreen extends ConsumerStatefulWidget {
  const ReportTraceabilityScreen({super.key});
  @override
  ConsumerState<ReportTraceabilityScreen> createState() => _ReportTraceabilityScreenState();
}

class _ReportTraceabilityScreenState extends ConsumerState<ReportTraceabilityScreen> {
  DateTime _desde = DateTime.now().subtract(const Duration(days: 30));
  DateTime _hasta = DateTime.now();
  String? _campaignId;
  Map<String, double> _tiempos = {};
  bool _cargandoTiempos = false;

  String get _periodo => '${AppDateUtils.fechaVisible(_desde)} → ${AppDateUtils.fechaVisible(_hasta)}';

  Future<void> _cargarTiempos(List<DonationModel> l) async {
    setState(() => _cargandoTiempos = true);
    final hist = await ref.read(donationRepositoryProvider).obtenerHistoriales(l.map((d) => d.id).toList());
    if (mounted) setState(() { _tiempos = ReportService.tiemposPromedioHoras(hist); _cargandoTiempos = false; });
  }

  @override
  Widget build(BuildContext context) {
    final donAll = ref.watch(allDonationsProvider).value ?? [];
    final camps = ref.watch(campaignsProvider).value?.data ?? [];
    final l = ReportService.filtrarDonaciones(donAll, _desde, _hasta, _campaignId);
    final estados = ReportService.porEstado(l);
    const orden = ['Pendiente', 'En Revision', 'Aprobado', 'Entregado'];
    final maxEstado = orden.map((e) => estados[e] ?? 0).fold<int>(0, (a, b) => b > a ? b : a);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Trazabilidad y Tiempos'),
        actions: [IconButton(icon: const Icon(Icons.picture_as_pdf), onPressed: () => _exportar(l, estados, camps, donAll))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ReportFilterBar(desde: _desde, hasta: _hasta, campaignId: _campaignId, campaigns: camps,
              onChanged: (d, h, c) { setState(() { _desde = d; _hasta = h; _campaignId = c; }); _cargarTiempos(ReportService.filtrarDonaciones(donAll, d, h, c)); }),
          const SizedBox(height: 8),
          Text('Embudo de trazabilidad', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final e in orden)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [
                SizedBox(width: 100, child: Text(e, style: const TextStyle(fontSize: 12))),
                Expanded(child: FractionallySizedBox(
                  widthFactor: maxEstado == 0 ? 0 : ((estados[e] ?? 0) / maxEstado).clamp(0.0, 1.0),
                  child: Container(height: 22, decoration: BoxDecoration(color: colorEstado(e), borderRadius: BorderRadius.circular(4)),
                      alignment: Alignment.centerRight, padding: const EdgeInsets.only(right: 6),
                      child: Text('${estados[e] ?? 0}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)))),
                ),
              ]),
            ),
          Card(color: Colors.red.shade50, child: ListTile(
            leading: const Icon(Icons.cancel, color: Colors.red),
            title: const Text('Rechazadas (fuera del ciclo)'),
            trailing: Text('${estados['Rechazado'] ?? 0}', style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.red)),
          )),
          const SizedBox(height: 16),
          Row(children: [
            Text('Tiempos promedio entre estados', style: Theme.of(context).textTheme.titleMedium),
            if (_cargandoTiempos) const Padding(padding: EdgeInsets.only(left: 8), child: SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))),
          ]),
          const SizedBox(height: 8),
          if (_tiempos.isEmpty)
            const Text('Sin transiciones suficientes en el periodo.', style: TextStyle(fontSize: 12))
          else
            for (final t in _tiempos.entries)
              ListTile(dense: true, leading: const Icon(Icons.schedule), title: Text(t.key, style: const TextStyle(fontSize: 13)),
                  trailing: Text(t.value < 24 ? '${t.value.toStringAsFixed(1)} h' : '${(t.value / 24).toStringAsFixed(1)} d',
                      style: const TextStyle(fontWeight: FontWeight.bold))),
          const SizedBox(height: 8),
          FilledButton.tonal(onPressed: () => _cargarTiempos(l), child: const Text('Recalcular tiempos')),
        ],
      ),
    );
  }

  Future<void> _exportar(List<DonationModel> l, Map<String, int> estados, List<CampaignModel> camps, List<DonationModel> donAll) async {
    final perfil = ref.read(currentUserProvider).value;
    await ReportPdfService.exportar(
      meta: ReportMeta(titulo: 'Reporte de Trazabilidad y Tiempos', periodo: _periodo,
          generadoPor: '${perfil?.nombre ?? ''} (${perfil?.rol ?? ''})',
          filtros: _campaignId == null ? 'Todas las campañas' : ReportService.nombreCampana(_campaignId!, camps, donAll)),
      kpis: [
        for (final e in estados.entries) KpiPdf('${e.value}', e.key),
      ],
      tituloTabla: 'Tiempos promedio entre transiciones',
      headers: ['Transición', 'Promedio'],
      tabla: [
        for (final t in _tiempos.entries) [t.key, t.value < 24 ? '${t.value.toStringAsFixed(1)} horas' : '${(t.value / 24).toStringAsFixed(1)} días'],
      ],
    );
  }
}
