// (nuevo) R4: ranking de campañas con aprobación, rechazo y CO₂.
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

class ReportCampaignsScreen extends ConsumerStatefulWidget {
  const ReportCampaignsScreen({super.key});
  @override
  ConsumerState<ReportCampaignsScreen> createState() => _ReportCampaignsScreenState();
}

class _ReportCampaignsScreenState extends ConsumerState<ReportCampaignsScreen> {
  DateTime _desde = DateTime.now().subtract(const Duration(days: 30));
  DateTime _hasta = DateTime.now();
  String? _campaignId;

  String get _periodo => '${AppDateUtils.fechaVisible(_desde)} → ${AppDateUtils.fechaVisible(_hasta)}';

  @override
  Widget build(BuildContext context) {
    final donAll = ref.watch(allDonationsProvider).value ?? [];
    final camps = ref.watch(campaignsProvider).value?.data ?? [];
    final l = ReportService.filtrarDonaciones(donAll, _desde, _hasta, _campaignId);
    final porCamp = ReportService.porCampana(l);
    final maxDon = porCamp.values.fold<int>(0, (a, b) => b.length > a ? b.length : a);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rendimiento por Campaña'),
        actions: [IconButton(icon: const Icon(Icons.picture_as_pdf), onPressed: () => _exportar(porCamp, camps, donAll))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ReportFilterBar(desde: _desde, hasta: _hasta, campaignId: _campaignId, campaigns: camps,
              onChanged: (d, h, c) => setState(() { _desde = d; _hasta = h; _campaignId = c; })),
          const SizedBox(height: 8),
          for (final e in (porCamp.entries.toList()..sort((a, b) => b.value.length.compareTo(a.value.length))))
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(ReportService.nombreCampana(e.key, camps, donAll), style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    BarRow(label: 'Donaciones', value: e.value.length.toDouble(), max: maxDon.toDouble()),
                    Wrap(spacing: 12, children: [
                      Text('Aprobadas/Entregadas: ${ReportService.validas(e.value).length}', style: const TextStyle(fontSize: 12, color: Colors.green)),
                      Text('Rechazadas: ${e.value.where((d) => d.estadoTrazabilidad == 'Rechazado').length}', style: const TextStyle(fontSize: 12, color: Colors.red)),
                      Text('CO₂: ${ReportService.co2Total(ReportService.validas(e.value)).toStringAsFixed(1)} kg', style: const TextStyle(fontSize: 12, color: Colors.teal)),
                    ]),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _exportar(Map<String, List<DonationModel>> porCamp, List<CampaignModel> camps, List<DonationModel> donAll) async {
    final perfil = ref.read(currentUserProvider).value;
    await ReportPdfService.exportar(
      meta: ReportMeta(titulo: 'Reporte de Rendimiento por Campaña', periodo: _periodo,
          generadoPor: '${perfil?.nombre ?? ''} (${perfil?.rol ?? ''})',
          filtros: _campaignId == null ? 'Todas las campañas' : ReportService.nombreCampana(_campaignId!, camps, donAll)),
      kpis: [
        KpiPdf('${porCamp.length}', 'Campañas con donaciones'),
        KpiPdf('${porCamp.values.fold<int>(0, (a, b) => a + b.length)}', 'Donaciones totales'),
      ],
      tituloTabla: 'Detalle por campaña',
      headers: ['Campaña', 'Donaciones', 'Aprob/Entr', 'Rechazadas', '% Rechazo', 'Kg CO₂'],
      tabla: [
        for (final e in (porCamp.entries.toList()..sort((a, b) => b.value.length.compareTo(a.value.length))))
          [
            ReportService.nombreCampana(e.key, camps, donAll),
            '${e.value.length}',
            '${ReportService.validas(e.value).length}',
            '${e.value.where((d) => d.estadoTrazabilidad == 'Rechazado').length}',
            e.value.isEmpty ? '0%' : '${(e.value.where((d) => d.estadoTrazabilidad == 'Rechazado').length * 100 / e.value.length).toStringAsFixed(1)}%',
            ReportService.co2Total(ReportService.validas(e.value)).toStringAsFixed(1),
          ],
      ],
    );
  }
}
