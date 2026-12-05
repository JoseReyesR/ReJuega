// (nuevo) Pruebas unitarias de modelos de dominio.
// (nuevo) Valida construcción, conversión a mapa y desde mapa.
import 'package:flutter_test/flutter_test.dart';
import 'package:rejuega_flutter/model/app_models.dart';
import 'package:rejuega_flutter/model/user_model.dart';

void main() {
  group('DonationModel', () {
    test('construye correctamente con todos los campos', () {
      final d = DonationModel(
        id: 'd1', uid: 'u1', campaignFirestoreId: 'c1',
        campaignTitulo: 'Navidad', nombre: 'Oso', descripcion: 'Peluche',
        condicion: 'Buen Estado', fotoUrl: 'https://example.com/oso.jpg',
        estadoTrazabilidad: 'Pendiente', motivoRechazo: null,
        materialTipo: 'Plástico', co2AhorradoKg: 2.5,
        fechaRegistro: 1701302400000, historial: [],
      );

      expect(d.id, 'd1');
      expect(d.uid, 'u1');
      expect(d.nombre, 'Oso');
      expect(d.co2AhorradoKg, 2.5);
      expect(d.historial, isEmpty);
    });

    test('toFirestoreMap retorna mapa con todos los campos', () {
      final d = DonationModel(
        id: 'd1', uid: 'u1', campaignFirestoreId: 'c1',
        nombre: 'Oso', co2AhorradoKg: 2.5,
        estadoTrazabilidad: 'Pendiente',
        fechaRegistro: 1701302400000, historial: [],
      );

      final mapa = d.toFirestoreMap();
      expect(mapa['id'], 'd1');
      expect(mapa['uid'], 'u1');
      expect(mapa['nombre'], 'Oso');
      expect(mapa['co2AhorradoKg'], 2.5);
    });
  });

  group('UserModel', () {
    test('construye correctamente', () {
      final u = UserModel(
        uid: 'u1', nombre: 'Juan', correo: 'juan@test.com',
        rol: 'Donante', telefono: '999888777',
      );

      expect(u.uid, 'u1');
      expect(u.nombre, 'Juan');
      expect(u.rol, 'Donante');
    });

    test('esAdministrador retorna true solo para Administrador', () {
      final admin = UserModel(uid: 'u1', nombre: 'A', correo: 'a@t.com', rol: 'Administrador');
      final gestor = UserModel(uid: 'u2', nombre: 'G', correo: 'g@t.com', rol: 'Gestor');
      final donante = UserModel(uid: 'u3', nombre: 'D', correo: 'd@t.com', rol: 'Donante');

      expect(admin.esAdministrador, true);
      expect(gestor.esAdministrador, false);
      expect(donante.esAdministrador, false);
    });

    test('esGestorOAdmin retorna true para Gestor y Admin', () {
      final admin = UserModel(uid: 'u1', nombre: 'A', correo: 'a@t.com', rol: 'Administrador');
      final gestor = UserModel(uid: 'u2', nombre: 'G', correo: 'g@t.com', rol: 'Gestor');
      final donante = UserModel(uid: 'u3', nombre: 'D', correo: 'd@t.com', rol: 'Donante');

      expect(admin.esGestorOAdmin, true);
      expect(gestor.esGestorOAdmin, true);
      expect(donante.esGestorOAdmin, false);
    });
  });

  group('CampaignModel', () {
    test('construye correctamente', () {
      final c = CampaignModel(
        id: 'c1', titulo: 'Navidad 2026', descripcion: 'Campaña navideña',
        fechaInicio: '2026-12-01', fechaFin: '2026-12-31',
        estado: 'Activa', imagenUrl: '', creadoPor: 'u1',
        fechaCreacion: 1701302400000,
      );

      expect(c.id, 'c1');
      expect(c.titulo, 'Navidad 2026');
      expect(c.estado, 'Activa');
    });
  });

  group('PuntoEntregaModel', () {
    test('construye con días y coordenadas', () {
      final p = PuntoEntregaModel(
        id: 'p1', nombre: 'Plaza Principal', direccion: 'Av. España 123',
        horario: 'Lun-Vie 8-18', dias: ['Lun', 'Mar', 'Mié', 'Jue', 'Vie'],
        horaInicio: '08:00', horaFin: '18:00',
        latitud: -8.1116, longitud: -79.0288,
        activo: true, creadoPor: 'u1',
      );

      expect(p.id, 'p1');
      expect(p.dias.length, 5);
      expect(p.activo, true);
      expect(p.latitud, -8.1116);
    });
  });

  group('HistorialEstado', () {
    test('construye y convierte a mapa', () {
      final h = HistorialEstado(
        estado: 'Aprobado',
        fecha: 1701302400000,
        cambiadoPor: 'admin1',
      );

      expect(h.estado, 'Aprobado');
      expect(h.cambiadoPor, 'admin1');

      final mapa = h.toMap();
      expect(mapa['estado'], 'Aprobado');
      expect(mapa['cambiadoPor'], 'admin1');
    });
  });
}