// (nuevo) Widgets reutilizables: colores, KPIs, barras y barra de filtros.
import 'package:flutter/material.dart';
import '../../../../data/models/app_models.dart';

Color colorEstado(String e) {
  switch (e) {
    case 'Pendiente': return Colors.orange;
    case 'En Revision': return Colors.blue;
    case 'Aprobado': return Colors.green;
    case 'Entregado': return Colors.teal;
    case 'Rechazado': return Colors.red;
    default: return Colors.grey;
  }
}

class KpiCard extends StatelessWidget {
  final String valor; final String etiqueta; final Color color; final IconData icon;
  const KpiCard({super.key, required this.valor, required this.etiqueta, required this.color, required this.icon});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 160,
      child: Card(
        color: color.withValues(alpha: 0.12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(valor, style: Theme.of(context).textTheme.titleLarge?.copyWith(color: color, fontWeight: FontWeight.bold)),
                    Text(etiqueta, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// (nuevo) Barra horizontal proporcional (gráfico simple y limpio).
class BarRow extends StatelessWidget {
  final String label; final double value; final double max; final Color color; final String suffix;
  const BarRow({super.key, required this.label, required this.value, required this.max, this.color = Colors.green, this.suffix = ''});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(width: 120, child: Text(label, style: const TextStyle(fontSize: 12), overflow: TextOverflow.ellipsis)),
          Expanded(
            child: Stack(
              children: [
                Container(height: 10, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(3))),
                FractionallySizedBox(
                  widthFactor: max == 0 ? 0 : (value / max).clamp(0.0, 1.0),
                  child: Container(height: 10, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          SizedBox(width: 56, child: Text('${value.toStringAsFixed(1)}$suffix', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }
}

// (nuevo) Filtros compartidos: rango de fechas + campaña.
class ReportFilterBar extends StatelessWidget {
  final DateTime desde; final DateTime hasta; final String? campaignId;
  final List<CampaignModel> campaigns;
  final void Function(DateTime, DateTime, String?) onChanged;
  const ReportFilterBar({super.key, required this.desde, required this.hasta, required this.campaignId, required this.campaigns, required this.onChanged});

  String _f(DateTime d) => '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _pick(BuildContext context, bool esDesde) async {
    final p = await showDatePicker(
      context: context,
      initialDate: esDesde ? desde : hasta,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (p != null) {
      onChanged(esDesde ? p : desde, esDesde ? hasta : p, campaignId);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pick(context, true),
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text('Desde: ${_f(desde)}', style: const TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pick(context, false),
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text('Hasta: ${_f(hasta)}', style: const TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: campaignId,
              decoration: const InputDecoration(labelText: 'Campaña', isDense: true),
              items: [
                const DropdownMenuItem(value: null, child: Text('Todas las campañas')),
                ...campaigns.map((c) => DropdownMenuItem(value: c.id, child: Text(c.titulo, overflow: TextOverflow.ellipsis))),
              ],
              onChanged: (v) => onChanged(desde, hasta, v),
            ),
          ],
        ),
      ),
    );
  }
}
