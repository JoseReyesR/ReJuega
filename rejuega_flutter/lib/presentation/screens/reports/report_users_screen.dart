// (nuevo) R8: composición por rol, altas por mes e inactivos. SOLO Administrador.
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../data/models/user_model.dart';
import '../../../data/services/report_pdf_service.dart';
import '../../../data/services/report_service.dart';
import '../../../state/auth_providers.dart';
import '../../../state/data_providers.dart';
import 'widgets/report_widgets.dart';

class ReportUsersScreen extends ConsumerWidget {
  const ReportUsersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final perfil = ref.watch(currentUserProvider).value;
    final users = ref.watch(allUsersProvider).value ?? [];
    final donAll = ref.watch(allDonationsProvider).value ?? [];

    // (nuevo) Guardia: solo Admin.
    if (perfil?.esAdministrador != true) {
      return Scaffold(appBar: AppBar(title: const Text('Usuarios y Roles')),
          body: const Center(child: Text('Acceso exclusivo para Administradores.')));
    }

    final porRol = <String, int>{'Donante': 0, 'Gestor': 0, 'Administrador': 0};
    for (final u in users) porRol[u.rol] = (porRol[u.rol] ?? 0) + 1;
    final altas = ReportService.altasPorMes(users, 6);
    final maxAltas = altas.values.fold<int>(0, (a, b) => b > a ? b : a);
    final uidsConDon = donAll.map((d) => d.uid).toSet();
    final inactivos = users.where((u) => u.rol == 'Donante' && !uidsConDon.contains(u.uid)).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Usuarios y Roles'),
        actions: [IconButton(icon: const Icon(Icons.picture_as_pdf), onPressed: () => _exportar(ref, users, porRol, altas, inactivos))],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(spacing: 8, runSpacing: 8, children: [
            KpiCard(valor: '${users.length}', etiqueta: 'Usuarios totales', color: Colors.blue, icon: Icons.people),
            KpiCard(valor: '${porRol['Donante'] ?? 0}', etiqueta: 'Donantes', color: Colors.green, icon: Icons.volunteer_activism),
            KpiCard(valor: '${porRol['Gestor'] ?? 0}', etiqueta: 'Gestores', color: Colors.orange, icon: Icons.badge),
            KpiCard(valor: '${porRol['Administrador'] ?? 0}', etiqueta: 'Administradores', color: Colors.red, icon: Icons.admin_panel_settings),
            KpiCard(valor: '${inactivos.length}', etiqueta: 'Donantes sin donaciones', color: Colors.grey, icon: Icons.person_off),
          ]),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: PieChart(PieChartData(sections: [
              for (final e in porRol.entries)
                if (e.value > 0)
                  PieChartSectionData(value: e.value.toDouble(), color: AppColors.colorForRol(e.key), title: '${e.value}', radius: 70,
                      titleStyle: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.bold)),
            ])),
          ),
          const SizedBox(height: 16),
          Text('Altas por mes (últimos 6 meses)', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final a in altas.entries)
            BarRow(label: a.key, value: a.value.toDouble(), max: maxAltas.toDouble(), color: Colors.blue),
          const SizedBox(height: 16),
          Text('Listado de usuarios', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          for (final u in users)
            ListTile(dense: true,
                leading: CircleAvatar(backgroundColor: AppColors.colorForRol(u.rol).withValues(alpha: 0.2),
                    child: Text(u.nombre.isNotEmpty ? u.nombre[0].toUpperCase() : '?', style: TextStyle(color: AppColors.colorForRol(u.rol)))),
                title: Text(u.nombre, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                subtitle: Text(u.correo, style: const TextStyle(fontSize: 11)),
                trailing: Text(u.rol, style: TextStyle(fontSize: 11, color: AppColors.colorForRol(u.rol), fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Future<void> _exportar(WidgetRef ref, List<UserModel> users, Map<String, int> porRol, Map<String, int> altas, List<UserModel> inactivos) async {
    final perfil = ref.read(currentUserProvider).value;
    await ReportPdfService.exportar(
      meta: ReportMeta(titulo: 'Reporte de Usuarios y Roles', periodo: 'Histórico completo',
          generadoPor: '${perfil?.nombre ?? ''} (${perfil?.rol ?? ''})', filtros: 'Sin filtros (solo Admin)'),
      kpis: [
        KpiPdf('${users.length}', 'Usuarios totales'),
        for (final e in porRol.entries) KpiPdf('${e.value}', e.key),
        KpiPdf('${inactivos.length}', 'Donantes inactivos'),
      ],
      tituloBarras: 'Altas por mes',
      barras: [for (final a in altas.entries) BarraPdf(a.key, a.value.toDouble())],
      tituloTabla: 'Listado de usuarios',
      headers: ['Nombre', 'Correo', 'Rol'],
      tabla: [for (final u in users) [u.nombre, u.correo, u.rol]],
    );
  }
}
