// (nuevo) R6: rechazos con motivo, tasa global y por campaña.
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

class ReportRejectionsScreen extends ConsumerStatefulWidget {
  const ReportRejectionsScreen({super.key});
  @override
  ConsumerState<ReportRejectionsScreen> createState() => _ReportRejectionsScreenState();
}

class _ReportRejectionsScreenState extends ConsumerState<ReportRejectionsScreen> {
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
    final rech = l.where((d) => d.estadoTrazabilidad == 'Rechazado').toList();
    final tasa = l.isEmpty ? 0.0 : rech.length * 100 / l.length;
    final porCamp = <String, int>{};
    for (final d in rech) porCamp[d.campaignFirestoreId] = (porCamp[d.campaignFirestoreId] ?? 0) + 1;
    final maxCamp = porCamp.values.fold<int>(0, (a, b) => b > a ? b : a);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Rechazos y Calidad'),
        actions: [IconButton(icon: const Icon(Icons.picture_as_pdf), onPressed: () => _exportar(l, rech, tasa, porCamp, camps, donAll, users))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ReportFilterBar(desde: _desde, hasta: _hasta, campaignId: _campaignId, campaigns: camps,
              onChanged: (d, h, c) => setState(() { _desde = d; _hasta = h; _campaignId = c; })),
          Wrap(spacing: 8, runSpacing: 8, children: [
            KpiCard(valor: '${rech.length}', etiqueta: 'Donaciones rechazadas', color: Colors.red, icon: Icons.cancel),
            KpiCard(valor: '${tasa.toStringAsFixed(1)}%', etiqueta: 'Tasa de rechazo', color: Colors.orange, icon: Icons.percent),
          ]),
          const SizedBox(height: 16),
          Text('Rechazos por campaña', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (porCamp.isEmpty) const Text('Sin rechazos en el periodo. 🎉')
          else
            for (final e in porCamp.entries)
              BarRow(label: ReportService.nombreCampana(e.key, camps, donAll), value: e.value.toDouble(), max: maxCamp.toDouble(), color: Colors.red),
          const SizedBox(height: 16),
          Text('Detalle de rechazos', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final d in rech)
            Card(
              child: ListTile(
                leading: const Icon(Icons.report_gmailerrorred, color: Colors.red),
                title: Text(d.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('Donante: ${ReportService.nombreUsuario(d.uid, users)}\nCampaña: ${ReportService.nombreCampana(d.campaignFirestoreId, camps, donAll)}\nMotivo: ${d.motivoRechazo ?? 'Sin motivo registrado'}'),
                isThreeLine: true,
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _exportar(List<DonationModel> l, List<DonationModel> rech, double tasa, Map<String, int> porCamp, List<CampaignModel> camps, List<DonationModel> donAll, List<UserModel> users) async {
    final perfil = ref.read(currentUserProvider).value;
    await ReportPdfService.exportar(
      meta: ReportMeta(titulo: 'Reporte de Rechazos y Calidad', periodo: _periodo,
          generadoPor: '${perfil?.nombre ?? ''} (${perfil?.rol ?? ''})',
          filtros: _campaignId == null ? 'Todas las campañas' : ReportService.nombreCampana(_campaignId!, camps, donAll)),
      kpis: [
        KpiPdf('${rech.length}', 'Rechazadas'),
        KpiPdf('${tasa.toStringAsFixed(1)}%', 'Tasa de rechazo'),
        KpiPdf('${l.length}', 'Donaciones evaluadas'),
      ],
      tituloBarras: 'Rechazos por campaña',
      barras: [for (final e in porCamp.entries) BarraPdf(ReportService.nombreCampana(e.key, camps, donAll), e.value.toDouble())],
      tituloTabla: 'Detalle de rechazos',
      headers: ['Juguete', 'Donante', 'Campaña', 'Motivo', 'Fecha'],
      tabla: [
        for (final d in rech)
          [d.nombre, ReportService.nombreUsuario(d.uid, users), ReportService.nombreCampana(d.campaignFirestoreId, camps, donAll),
           d.motivoRechazo ?? '-', AppDateUtils.fechaHora(d.fechaRegistro)],
      ],
    );
  }
}
