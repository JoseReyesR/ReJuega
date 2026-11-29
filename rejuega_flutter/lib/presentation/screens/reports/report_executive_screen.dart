// (nuevo) R1: KPIs generales + dona por estado + exportación PDF.
import 'package:fl_chart/fl_chart.dart';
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

class ReportExecutiveScreen extends ConsumerStatefulWidget {
  const ReportExecutiveScreen({super.key});
  @override
  ConsumerState<ReportExecutiveScreen> createState() => _ReportExecutiveScreenState();
}

class _ReportExecutiveScreenState extends ConsumerState<ReportExecutiveScreen> {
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
    final estados = ReportService.porEstado(l);
    final co2 = ReportService.co2Total(ReportService.validas(l));
    final nuevos = users.where((u) => u.fechaRegistro >= DateTime(_desde.year, _desde.month, _desde.day).millisecondsSinceEpoch && u.fechaRegistro <= DateTime(_hasta.year, _hasta.month, _hasta.day, 23, 59, 59).millisecondsSinceEpoch).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resumen Ejecutivo'),
        actions: [IconButton(icon: const Icon(Icons.picture_as_pdf), tooltip: 'Exportar PDF', onPressed: () => _exportar(l, estados, co2, nuevos, camps, donAll, users))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ReportFilterBar(desde: _desde, hasta: _hasta, campaignId: _campaignId, campaigns: camps,
              onChanged: (d, h, c) => setState(() { _desde = d; _hasta = h; _campaignId = c; })),
          Wrap(spacing: 8, runSpacing: 8, children: [
            KpiCard(valor: '${l.length}', etiqueta: 'Donaciones', color: Colors.green, icon: Icons.volunteer_activism),
            KpiCard(valor: '${(estados['Aprobado'] ?? 0) + (estados['Entregado'] ?? 0)}', etiqueta: 'Aprobadas/Entregadas', color: Colors.teal, icon: Icons.check_circle),
            KpiCard(valor: '${(estados['Pendiente'] ?? 0) + (estados['En Revision'] ?? 0)}', etiqueta: 'En proceso', color: Colors.orange, icon: Icons.hourglass_empty),
            KpiCard(valor: '${estados['Rechazado'] ?? 0}', etiqueta: 'Rechazadas', color: Colors.red, icon: Icons.cancel),
            KpiCard(valor: co2.toStringAsFixed(1), etiqueta: 'Kg CO₂ evitados', color: Colors.green.shade700, icon: Icons.eco),
            KpiCard(valor: '$nuevos', etiqueta: 'Usuarios nuevos', color: Colors.blue, icon: Icons.person_add),
          ]),
          const SizedBox(height: 20),
          SizedBox(
            height: 220,
            child: PieChart(PieChartData(
              sections: [
                for (final e in estados.entries)
                  if (e.value > 0)
                    PieChartSectionData(
                      value: e.value.toDouble(),
                      color: colorEstado(e.key),
                      title: '${e.value}',
                      radius: 70,
                      titleStyle: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.bold),
                    ),
              ],
            )),
          ),
          const SizedBox(height: 12),
          Wrap(spacing: 12, runSpacing: 6, children: [
            for (final e in estados.entries)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: colorEstado(e.key), shape: BoxShape.circle)),
                const SizedBox(width: 4),
                Text('${e.key} (${e.value})', style: const TextStyle(fontSize: 12)),
              ]),
          ]),
        ],
      ),
    );
  }

  Future<void> _exportar(List<DonationModel> don, Map<String, int> estados, double co2, int nuevos, List<CampaignModel> camps, List<DonationModel> donAll, List<UserModel> users) async {
    final perfil = ref.read(currentUserProvider).value;
    final porCamp = ReportService.porCampana(don);
    await ReportPdfService.exportar(
      meta: ReportMeta(
        titulo: 'Reporte Resumen Ejecutivo',
        periodo: _periodo,
        generadoPor: '${perfil?.nombre ?? ''} (${perfil?.rol ?? ''})',
        filtros: _campaignId == null ? 'Todas las campañas' : ReportService.nombreCampana(_campaignId!, camps, donAll),
      ),
      kpis: [
        KpiPdf('${don.length}', 'Donaciones del periodo'),
        KpiPdf('${(estados['Aprobado'] ?? 0) + (estados['Entregado'] ?? 0)}', 'Aprobadas/Entregadas'),
        KpiPdf('${(estados['Pendiente'] ?? 0) + (estados['En Revision'] ?? 0)}', 'En proceso'),
        KpiPdf('${estados['Rechazado'] ?? 0}', 'Rechazadas'),
        KpiPdf('${co2.toStringAsFixed(1)} kg', 'CO₂ evitado'),
        KpiPdf('$nuevos', 'Usuarios nuevos'),
      ],
      tituloBarras: 'Donaciones por campaña',
      barras: [
        for (final e in porCamp.entries)
          BarraPdf(ReportService.nombreCampana(e.key, camps, donAll), e.value.length.toDouble()),
      ],
      tituloTabla: 'Distribución por estado',
      headers: ['Estado', 'Cantidad', '% del total'],
      tabla: [
        for (final e in estados.entries)
          [e.key, '${e.value}', don.isEmpty ? '0%' : '${(e.value * 100 / don.length).toStringAsFixed(1)}%'],
      ],
    );
  }
}
