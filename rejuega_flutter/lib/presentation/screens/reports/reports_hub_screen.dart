// (nuevo) Hub con tarjetas por tipo de reporte. R8 solo Admin.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/router/app_router.dart';
import '../../../state/auth_providers.dart';

class ReportsHubScreen extends ConsumerWidget {
  const ReportsHubScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final esAdmin = ref.watch(currentUserProvider).value?.esAdministrador ?? false;

    final reportes = <Map<String, dynamic>>[
      {'icon': Icons.dashboard, 'titulo': 'Resumen Ejecutivo', 'desc': 'Pulso general: donaciones, estados y CO₂ del periodo.', 'route': AppRoutes.reporteEjecutivo},
      {'icon': Icons.timeline, 'titulo': 'Trazabilidad y Tiempos', 'desc': 'Embudo de estados y tiempos promedio de revisión.', 'route': AppRoutes.reporteTrazabilidad},
      {'icon': Icons.eco, 'titulo': 'Impacto Ambiental', 'desc': 'Kg de CO₂ evitados, materiales y equivalencias.', 'route': AppRoutes.reporteImpacto},
      {'icon': Icons.campaign, 'titulo': 'Rendimiento por Campaña', 'desc': 'Ranking de campañas con aprobación y rechazo.', 'route': AppRoutes.reporteCampanas},
      {'icon': Icons.report_gmailerrorred, 'titulo': 'Rechazos y Calidad', 'desc': 'Motivos de rechazo y tasas por campaña.', 'route': AppRoutes.reporteRechazos},
      {'icon': Icons.local_shipping, 'titulo': 'Logística de Recojo', 'desc': 'Eventos programados y puntos fijos activos.', 'route': AppRoutes.reporteLogistica},
      if (esAdmin)
        {'icon': Icons.people, 'titulo': 'Usuarios y Roles', 'desc': 'Composición por rol, altas por mes e inactivos.', 'route': AppRoutes.reporteUsuarios},
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Reportes')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: reportes.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (ctx, i) {
          final r = reportes[i];
          return Card(
            child: ListTile(
              leading: CircleAvatar(backgroundColor: Colors.green.shade50, child: Icon(r['icon'] as IconData, color: Colors.green.shade700)),
              title: Text(r['titulo'] as String, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(r['desc'] as String),
              trailing: const Icon(Icons.chevron_right),
              isThreeLine: true,
              onTap: () => context.push(r['route'] as String),
            ),
          );
        },
      ),
    );
  }
}
