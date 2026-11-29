// (nuevo) R3: CO₂ evitado, materiales y equivalencias (fórmulas de la app).
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/date_utils.dart';
import '../../../data/models/app_models.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/report_pdf_service.dart';
import '../../../data/services/report_service.dart';
import '../../../state/auth_providers.dart';
import '../../../state/campaign_providers.dart';
import '../../../state/data_providers.dart';
import 'widgets/report_widgets.dart';

class ReportImpactScreen extends ConsumerStatefulWidget {
  const ReportImpactScreen({super.key});
  @override
  ConsumerState<ReportImpactScreen> createState() => _ReportImpactScreenState();
}

class _ReportImpactScreenState extends ConsumerState<ReportImpactScreen> {
  DateTime _desde = DateTime.now().subtract(const Duration(days: 30));
  DateTime _hasta = DateTime.now();
  String? _campaignId;

  String get _periodo => '${AppDateUtils.fechaVisible(_desde)} → ${AppDateUtils.fechaVisible(_hasta)}';

  @override
  Widget build(BuildContext context) {
    final donAll = ref.watch(allDonationsProvider).value ?? [];
    final camps = ref.watch(campaignsProvider).value?.data ?? [];
    final users = ref.watch(allUsersProvider).value ?? [];
    final l = ReportService.filtrarDonaciones(donAll, _desde, _hasta, _campaignId);
    final val = ReportService.validas(l);
    final co2 = ReportService.co2Total(val);
    final mats = ReportService.porMaterial(val);
    final maxMat = mats.values.fold<double>(0, (a, b) => b > a ? b : a);
    final top = ReportService.topDonantes(val, users, 5);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Impacto Ambiental'),
        actions: [IconButton(icon: const Icon(Icons.picture_as_pdf), onPressed: () => _exportar(val, co2, mats, top, camps, donAll))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ReportFilterBar(desde: _desde, hasta: _hasta, campaignId: _campaignId, campaigns: camps,
              onChanged: (d, h, c) => setState(() { _desde = d; _hasta = h; _campaignId = c; })),
          Wrap(spacing: 8, runSpacing: 8, children: [
            KpiCard(valor: co2.toStringAsFixed(1), etiqueta: 'Kg CO₂ evitados', color: Colors.green.shade700, icon: Icons.eco),
            KpiCard(valor: (co2 / 22).toStringAsFixed(1), etiqueta: 'Árboles en 1 año', color: Colors.green, icon: Icons.park),
            KpiCard(valor: (co2 / 0.21).toStringAsFixed(0), etiqueta: 'Km de auto evitados', color: Colors.teal, icon: Icons.directions_car),
            KpiCard(valor: '${val.length}', etiqueta: 'Donaciones válidas', color: Colors.blue, icon: Icons.check_circle),
          ]),
          const SizedBox(height: 16),
          Text('CO₂ por material', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final m in (mats.entries.toList()..sort((a, b) => b.value.compareTo(a.value))))
            BarRow(label: m.key, value: m.value, max: maxMat, suffix: ' kg'),
          const SizedBox(height: 16),
          Text('Top donantes por CO₂', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final t in top)
            ListTile(dense: true, leading: const Icon(Icons.emoji_events, color: Colors.amber),
                title: Text('${t[0]}', style: const TextStyle(fontSize: 13)),
                trailing: Text('${t[1]} don · ${(t[2] as double).toStringAsFixed(1)} kg', style: const TextStyle(fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  Future<void> _exportar(List<DonationModel> val, double co2, Map<String, double> mats, List<List<dynamic>> top, List<CampaignModel> camps, List<DonationModel> donAll) async {
    final perfil = ref.read(currentUserProvider).value;
    await ReportPdfService.exportar(
      meta: ReportMeta(titulo: 'Reporte de Impacto Ambiental', periodo: _periodo,
          generadoPor: '${perfil?.nombre ?? ''} (${perfil?.rol ?? ''})',
          filtros: _campaignId == null ? 'Todas las campañas' : ReportService.nombreCampana(_campaignId!, camps, donAll)),
      kpis: [
        KpiPdf('${co2.toStringAsFixed(1)} kg', 'CO₂ evitado'),
        KpiPdf((co2 / 22).toStringAsFixed(1), 'Árboles en 1 año'),
        KpiPdf((co2 / 0.21).toStringAsFixed(0), 'Km auto evitados'),
        KpiPdf('${val.length}', 'Donaciones válidas'),
      ],
      tituloBarras: 'CO₂ por material (kg)',
      barras: [for (final m in (mats.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))) BarraPdf(m.key, m.value, ' kg')],
      tituloTabla: 'Top donantes por CO₂',
      headers: ['Donante', 'Donaciones', 'Kg CO₂'],
      tabla: [for (final t in top) ['${t[0]}', '${t[1]}', (t[2] as double).toStringAsFixed(1)]],
    );
  }
}
