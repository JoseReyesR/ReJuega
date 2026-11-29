// (nuevo) R7: eventos del periodo + puntos fijos activos y cobertura.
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

class ReportLogisticsScreen extends ConsumerStatefulWidget {
  const ReportLogisticsScreen({super.key});
  @override
  ConsumerState<ReportLogisticsScreen> createState() => _ReportLogisticsScreenState();
}

class _ReportLogisticsScreenState extends ConsumerState<ReportLogisticsScreen> {
  DateTime _desde = DateTime.now().subtract(const Duration(days: 30));
  DateTime _hasta = DateTime.now();
  String? _campaignId;

  String get _periodo => '${AppDateUtils.fechaVisible(_desde)} → ${AppDateUtils.fechaVisible(_hasta)}';

  @override
  Widget build(BuildContext context) {
    final evAll = ref.watch(allPickupEventsProvider).value ?? [];
    final puntos = ref.watch(allDeliveryPointsProvider).value ?? [];
    final camps = ref.watch(campaignsProvider).value?.data ?? [];
    final donAll = ref.watch(allDonationsProvider).value ?? [];
    final evs = ReportService.eventosEnPeriodo(evAll, _desde, _hasta, _campaignId);
    final activos = puntos.where((p) => p.activo).toList();
    final diasCubiertos = <String>{};
    for (final p in activos) diasCubiertos.addAll(p.dias);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Logística de Recojo'),
        actions: [IconButton(icon: const Icon(Icons.picture_as_pdf), onPressed: () => _exportar(evs, activos, diasCubiertos, camps, donAll))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ReportFilterBar(desde: _desde, hasta: _hasta, campaignId: _campaignId, campaigns: camps,
              onChanged: (d, h, c) => setState(() { _desde = d; _hasta = h; _campaignId = c; })),
          Wrap(spacing: 8, runSpacing: 8, children: [
            KpiCard(valor: '${evs.length}', etiqueta: 'Eventos en el periodo', color: Colors.blue, icon: Icons.event),
            KpiCard(valor: '${activos.length}', etiqueta: 'Puntos fijos activos', color: Colors.green, icon: Icons.place),
            KpiCard(valor: '${diasCubiertos.length}', etiqueta: 'Días cubiertos/semana', color: Colors.teal, icon: Icons.calendar_month),
          ]),
          const SizedBox(height: 16),
          Text('Eventos programados', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (evs.isEmpty) const Text('Sin eventos en el periodo.')
          else
            for (final e in evs)
              Card(child: ListTile(
                leading: const Icon(Icons.event, color: Colors.blue),
                title: Text(e.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${ReportService.nombreCampana(e.campaignId, camps, donAll)}\n${e.lugar} · ${AppDateUtils.fechaVisible(e.fecha)} ${e.hora}'),
                isThreeLine: true,
              )),
          const SizedBox(height: 16),
          Text('Puntos fijos activos', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final p in activos)
            Card(child: ListTile(
              leading: const Icon(Icons.place, color: Colors.green),
              title: Text(p.nombre, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${p.direccion}\n${p.dias.join(', ')} · ${p.horaInicio} a ${p.horaFin}'),
              isThreeLine: true,
            )),
        ],
      ),
    );
  }

  Future<void> _exportar(List<PickupEventModel> evs, List<PuntoEntregaModel> activos, Set<String> dias, List<CampaignModel> camps, List<DonationModel> donAll) async {
    final perfil = ref.read(currentUserProvider).value;
    await ReportPdfService.exportar(
      meta: ReportMeta(titulo: 'Reporte de Logística de Recojo', periodo: _periodo,
          generadoPor: '${perfil?.nombre ?? ''} (${perfil?.rol ?? ''})',
          filtros: _campaignId == null ? 'Todas las campañas' : ReportService.nombreCampana(_campaignId!, camps, donAll)),
      kpis: [
        KpiPdf('${evs.length}', 'Eventos en el periodo'),
        KpiPdf('${activos.length}', 'Puntos fijos activos'),
        KpiPdf('${dias.length}', 'Días cubiertos/semana'),
      ],
      tituloTabla: 'Eventos programados',
      headers: ['Evento', 'Campaña', 'Lugar', 'Fecha', 'Hora'],
      tabla: [for (final e in evs) [e.nombre, ReportService.nombreCampana(e.campaignId, camps, donAll), e.lugar, AppDateUtils.fechaVisible(e.fecha), e.hora]],
    );
  }
}
