// (nuevo) Toda la matemática de los reportes, reutilizada por pantalla y PDF.
import '../models/app_models.dart';
import '../models/user_model.dart';

class ReportService {
  ReportService._();

  // (nuevo) Donaciones dentro del rango de fechas y campaña opcional.
  static List<DonationModel> filtrarDonaciones(
      List<DonationModel> all, DateTime desde, DateTime hasta, String? campaignId) {
    final ini = DateTime(desde.year, desde.month, desde.day).millisecondsSinceEpoch;
    final fin = DateTime(hasta.year, hasta.month, hasta.day, 23, 59, 59).millisecondsSinceEpoch;
    return all.where((d) {
      if (d.fechaRegistro < ini || d.fechaRegistro > fin) return false;
      if (campaignId != null && d.campaignFirestoreId != campaignId) return false;
      return true;
    }).toList();
  }

  static Map<String, int> porEstado(List<DonationModel> l) {
    final m = <String, int>{
      'Pendiente': 0, 'En Revision': 0, 'Aprobado': 0, 'Entregado': 0, 'Rechazado': 0
    };
    for (final d in l) m[d.estadoTrazabilidad] = (m[d.estadoTrazabilidad] ?? 0) + 1;
    return m;
  }

  static double co2Total(List<DonationModel> l) =>
      l.fold(0, (s, d) => s + d.co2AhorradoKg);

  // (nuevo) Solo Aprobado/Entregado suman impacto (igual que Mi Huella).
  static List<DonationModel> validas(List<DonationModel> l) => l
      .where((d) => d.estadoTrazabilidad == 'Aprobado' || d.estadoTrazabilidad == 'Entregado')
      .toList();

  static Map<String, double> porMaterial(List<DonationModel> l) {
    final m = <String, double>{};
    for (final d in l) m[d.materialTipo] = (m[d.materialTipo] ?? 0) + d.co2AhorradoKg;
    return m;
  }

  static Map<String, List<DonationModel>> porCampana(List<DonationModel> l) {
    final m = <String, List<DonationModel>>{};
    for (final d in l) (m[d.campaignFirestoreId] ??= []).add(d);
    return m;
  }

  static String nombreCampana(String id, List<CampaignModel> camps, List<DonationModel> dons) {
    final c = camps.where((c) => c.id == id).toList();
    if (c.isNotEmpty) return c.first.titulo;
    final d = dons.where((d) => d.campaignFirestoreId == id && d.campaignTitulo.isNotEmpty).toList();
    return d.isNotEmpty ? d.first.campaignTitulo : 'Campaña desconocida';
  }

  static String nombreUsuario(String uid, List<UserModel> users) {
    final u = users.where((u) => u.uid == uid).toList();
    return u.isNotEmpty ? u.first.nombre : uid;
  }

  // (nuevo) Top donantes: [nombre, n° donaciones, co2].
  static List<List<dynamic>> topDonantes(List<DonationModel> l, List<UserModel> users, int n) {
    final porUser = <String, List<DonationModel>>{};
    for (final d in l) (porUser[d.uid] ??= []).add(d);
    final rows = porUser.entries.map((e) => <dynamic>[
          nombreUsuario(e.key, users), e.value.length, co2Total(e.value)
        ]).toList();
    rows.sort((a, b) => (b[1] as int).compareTo(a[1] as int));
    return rows.take(n).toList();
  }

  // (nuevo) Horas promedio entre transiciones consecutivas del historial.
  static Map<String, double> tiemposPromedioHoras(Map<String, List<HistorialEstado>> historiales) {
    final acum = <String, List<double>>{};
    for (final h in historiales.values) {
      final ord = [...h]..sort((a, b) => a.fecha.compareTo(b.fecha));
      for (var i = 1; i < ord.length; i++) {
        final dt = (ord[i].fecha - ord[i - 1].fecha) / 3600000.0;
        if (dt < 0) continue;
        final key = '${ord[i - 1].estado} → ${ord[i].estado}';
        (acum[key] ??= []).add(dt);
      }
    }
    return acum.map((k, v) => MapEntry(k, v.reduce((a, b) => a + b) / v.length));
  }

  static List<PickupEventModel> eventosEnPeriodo(
      List<PickupEventModel> evs, DateTime desde, DateTime hasta, String? campaignId) {
    final ini = DateTime(desde.year, desde.month, desde.day);
    final fin = DateTime(hasta.year, hasta.month, hasta.day);
    return evs.where((e) {
      final f = DateTime.tryParse(e.fecha) ?? DateTime(2000);
      if (f.isBefore(ini) || f.isAfter(fin)) return false;
      if (campaignId != null && e.campaignId != campaignId) return false;
      return true;
    }).toList();
  }

  // (nuevo) Altas de usuarios por mes (últimos N meses).
  static Map<String, int> altasPorMes(List<UserModel> users, int meses) {
    final now = DateTime.now();
    final m = <String, int>{};
    for (var i = meses - 1; i >= 0; i--) {
      final d = DateTime(now.year, now.month - i, 1);
      m['${d.year}-${d.month.toString().padLeft(2, '0')}'] = 0;
    }
    for (final u in users) {
      if (u.fechaRegistro <= 0) continue;
      final dt = DateTime.fromMillisecondsSinceEpoch(u.fechaRegistro);
      final key = '${dt.year}-${dt.month.toString().padLeft(2, '0')}';
      if (m.containsKey(key)) m[key] = m[key]! + 1;
    }
    return m;
  }
}
