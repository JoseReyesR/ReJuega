// (modificado) Script de reconciliación Firestore → MySQL
// (modificado) Usa API MODULAR de firebase-admin (v12+) y el pool con SSL de db.js
const path = require('path');
require('dotenv').config({ path: path.resolve(__dirname, '../.env') });

const { pool, firestore: dbFirestore } = require('../db');
const { initializeApp, cert, getApps } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

let fs = dbFirestore;

if (!fs) {
    let serviceAccount = null;
    if (process.env.FIREBASE_SERVICE_ACCOUNT_B64) {
        try {
            serviceAccount = JSON.parse(
                Buffer.from(process.env.FIREBASE_SERVICE_ACCOUNT_B64, 'base64').toString('utf8')
            );
        } catch (e) {
            console.error('❌ [sync] Error al decodificar FIREBASE_SERVICE_ACCOUNT_B64:', e.message);
        }
    } else {
        try {
            serviceAccount = require('../firebase-service-account.json');
        } catch (e) {}
    }

    if (serviceAccount && getApps().length === 0) {
        initializeApp({ credential: cert(serviceAccount) });
        fs = getFirestore();
    } else if (getApps().length > 0) {
        fs = getFirestore();
    }
}

// --- helpers de fecha ---
const aFecha = (ms) => ms ? new Date(Number(ms)).toISOString().slice(0, 10) : null;
const aDateTime = (ms) => ms ? new Date(Number(ms)).toISOString().slice(0, 19).replace('T', ' ') : null;

// (modificado) Función exportable para reusar desde server.js
async function reconcileFromFirebase() {
    if (!fs) {
        console.log('⏭️ Firestore no está configurado. Omitiendo reconciliación.');
        return 0;
    }

    // Asegura que un usuario exista para no violar FK
    async function ensureUser(uid) {
        if (!uid) return;
        await pool.execute(
            'INSERT IGNORE INTO users (firebase_uid, nombre, correo, rol) VALUES (?, ?, ?, ?)',
            [uid, 'Sincronizado', uid + '@sync.local', 'Donante']
        );
    }

    // Asegura que una campaña exista para no violar FK
    async function ensureCampaign(id, titulo) {
        if (!id) return;
        await pool.execute(
            'INSERT IGNORE INTO campaigns (id, titulo, descripcion, fecha_inicio, fecha_fin, estado) VALUES (?, ?, ?, ?, ?, ?)',
            [id, titulo || 'Campaña sincronizada', '', aFecha(Date.now()), aFecha(Date.now()), 'Activa']
        );
    }

    let n = 0;

    // Usuarios
    const snapU = await fs.collection('users').get();
    for (const doc of snapU.docs) {
        const u = doc.data();
        const [r] = await pool.execute(
            `INSERT INTO users (firebase_uid, nombre, correo, rol, ciudad, telefono, direccion, genero)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?)
             ON DUPLICATE KEY UPDATE rol = VALUES(rol)`,
            [
                doc.id,
                u.nombre || '',
                u.correo || (doc.id + '@sync.local'),
                u.rol || 'Donante',
                u.ciudad || '',
                u.telefono || '',
                u.direccion || '',
                u.genero || ''
            ]
        );
        if (r.affectedRows > 0) n += r.affectedRows;
    }

    // Campañas
    const snapC = await fs.collection('campaigns').get();
    for (const doc of snapC.docs) {
        const c = doc.data();
        await ensureUser(c.creadoPor);
        const [r] = await pool.execute(
            `INSERT IGNORE INTO campaigns (id,titulo,descripcion,fecha_inicio,fecha_fin,estado,imagen_url,creado_por)
             VALUES (?,?,?,?,?,?,?,?)`,
            [doc.id, c.titulo, c.descripcion || '', c.fechaInicio, c.fechaFin, c.estado || 'Activa', c.imagenUrl || null, c.creadoPor || null]
        );
        n += r.affectedRows;
    }

    // Donaciones + historial
    const snapD = await fs.collection('donations').get();
    for (const doc of snapD.docs) {
        const d = doc.data();
        const campaignRef = d.campaignFirestoreId || d.campaignId?.toString() || null;

        await ensureUser(d.uid);
        await ensureCampaign(campaignRef, d.campaignTitulo);

        const [r] = await pool.execute(
            `INSERT IGNORE INTO donations (id,user_id,campaign_id,nombre_juguete,descripcion,condicion,foto_url,estado_trazabilidad,motivo_rechazo,material_tipo,co2_ahorrado_kg,fecha_registro)
             VALUES (?,?,?,?,?,?,?,?,?,?,?,?)`,
            [doc.id, d.uid, campaignRef, d.nombre, d.descripcion || '', d.estado || 'Buen Estado',
             d.fotoUrl, d.estadoTrazabilidad || 'Pendiente', d.motivoRechazo || null,
             d.materialTipo || '', Number(d.co2AhorradoKg) || 0, d.fechaRegistro ? new Date(Number(d.fechaRegistro)).toISOString().slice(0, 19).replace('T', ' ') : null]
        );
        if (r.affectedRows > 0 && Array.isArray(d.historialEstados)) {
            for (const h of d.historialEstados) {
                await ensureUser(h.cambiadoPor);
                await pool.execute(
                    'INSERT IGNORE INTO donation_history (donation_id, estado, cambiado_por, fecha_cambio) VALUES (?,?,?,?)',
                    [doc.id, h.estado, h.cambiadoPor || null, aDateTime(h.fecha)]
                );
            }
        }
        n += r.affectedRows;
    }

    // Puntos de entrega
    const snapP = await fs.collection('deliveryPoints').get();
    for (const doc of snapP.docs) {
        const p = doc.data();
        await ensureUser(p.creadoPor);
        const [r] = await pool.execute(
            `INSERT IGNORE INTO delivery_points (id,nombre,direccion,horario,dias_atencion,hora_inicio,hora_fin,latitud,longitud,activo,creado_por)
             VALUES (?,?,?,?,?,?,?,?,?,?,?)`,
            [doc.id, p.nombre, p.direccion, p.horario || '', (p.dias || []).join(','),
             p.horaInicio || '', p.horaFin || '', Number(p.latitud), Number(p.longitud), !!p.activo, p.creadoPor || null]
        );
        n += r.affectedRows;
    }

    // Eventos de recojo
    const snapE = await fs.collection('pickupEvents').get();
    for (const doc of snapE.docs) {
        const e = doc.data();
        await ensureUser(e.creadoPor);
        await ensureCampaign(e.campaignId, e.campaignTitulo);
        const [r] = await pool.execute(
            `INSERT IGNORE INTO pickup_events (id,campaign_id,nombre,lugar,direccion,fecha,hora,latitud,longitud,activo,creado_por)
             VALUES (?,?,?,?,?,?,?,?,?,?,?)`,
            [doc.id, e.campaignId, e.nombre, e.lugar || '', e.direccion || '', e.fecha, e.hora,
             Number(e.latitud), Number(e.longitud), !!e.activo, e.creadoPor || null]
        );
        n += r.affectedRows;
    }

    // Galería
    const snapG = await fs.collection('campaignGallery').get();
    for (const doc of snapG.docs) {
        const g = doc.data();
        await ensureUser(g.subidoPor);
        await ensureCampaign(g.campaignId, g.campaignTitulo);
        const [r] = await pool.execute(
            'INSERT IGNORE INTO campaign_gallery (id,campaign_id,foto_url,descripcion,subido_por,fecha_subida) VALUES (?,?,?,?,?,?)',
            [doc.id, g.campaignId, g.fotoUrl, g.descripcion || '', g.subidoPor || null, aDateTime(g.fechaSubida)]
        );
        n += r.affectedRows;
    }

    // Notificaciones
    const snapN = await fs.collection('notifications').get();
    for (const doc of snapN.docs) {
        const x = doc.data();
        await ensureUser(x.uidDestinatario);
        const [r] = await pool.execute(
            'INSERT IGNORE INTO notifications (id,user_id,titulo,mensaje,donation_id,tipo,leida,fecha_creacion) VALUES (?,?,?,?,?,?,?,?)',
            [doc.id, x.uidDestinatario, x.titulo, x.mensaje, x.donacionId || null, x.tipo || 'general', !!x.leida, aDateTime(x.fechaCreacion)]
        );
        n += r.affectedRows;
    }

    console.log(`✅ Reconciliación completada: ${n} registros integrados a MySQL`);
    return n;
}

// (modificado) Si se ejecuta directo → corre y sale. Si se importa → solo exporta.
if (require.main === module) {
    reconcileFromFirebase()
        .then(() => process.exit(0))
        .catch(e => { console.error('❌', e); process.exit(1); });
}

module.exports = { reconcileFromFirebase };
