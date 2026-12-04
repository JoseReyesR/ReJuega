// server.js - Servidor Express completo con todos los endpoints
require('dotenv').config();
const express = require('express');
const cors = require('cors');

const { pool } = require('./db');

// (nuevo) Auto-reconciliación Firestore → MySQL al arrancar.
const { reconcileFromFirebase } = require('./scripts/sync-from-firebase');

// Importar todas las rutas
const materialRoutes = require('./src/routes/materialRoutes');
const campaignRoutes = require('./src/routes/campaignRoutes');
const donationRoutes = require('./src/routes/donationRoutes');
const userRoutes = require('./src/routes/userRoutes');
const deliveryPointRoutes = require('./src/routes/deliveryPointRoutes');
const pickupEventRoutes = require('./src/routes/pickupEventRoutes');
const campaignGalleryRoutes = require('./src/routes/campaignGalleryRoutes');
const notificationRoutes = require('./src/routes/notificationRoutes');

const app = express();
const PORT = process.env.PORT || 3000;

// Middlewares
app.use(cors({
    origin: (origin, callback) => callback(null, true),
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization'],
    credentials: true
}));
app.use(express.json());

// (nuevo) Health check para UptimeRobot y verificación rápida
app.get('/api/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ ok: true, db: true, uptime: Math.round(process.uptime()) });
  } catch (e) {
    res.status(500).json({ ok: false, db: false, error: e.message });
  }
});

// Ruta raíz
app.get('/', (req, res) => {
    res.status(200).json({
        app: 'ReJuega API',
        version: '1.0.0',
        status: 'OK',
        timestamp: new Date().toISOString(),
        endpoints: {
            salud: '/api/health',
            materiales: '/api/materiales',
            campañas: '/api/campaigns',
            donaciones: '/api/donations',
            usuarios: '/api/users',
            puntos_entrega: '/api/delivery-points',
            eventos_recojo: '/api/pickup-events',
            galeria: '/api/campaign-gallery',
            notificaciones: '/api/notifications'
        }
    });
});

// Registrar todas las rutas
app.use('/api/materiales', materialRoutes);
app.use('/api/campaigns', campaignRoutes);
app.use('/api/donations', donationRoutes);
app.use('/api/users', userRoutes);
app.use('/api/delivery-points', deliveryPointRoutes);
app.use('/api/pickup-events', pickupEventRoutes);
app.use('/api/campaign-gallery', campaignGalleryRoutes);
app.use('/api/notifications', notificationRoutes);

// Manejo de rutas no encontradas (404)
app.use((req, res) => {
    res.status(404).json({
        success: false,
        error: 'Ruta no encontrada',
        path: req.originalUrl,
        method: req.method
    });
});

// Manejo de errores global
app.use((err, req, res, next) => {
    console.error('Error:', err.message);
    res.status(500).json({
        success: false,
        error: 'Error interno del servidor',
        details: err.message
    });
});

// (modificado) Escuchar en 0.0.0.0 permite conexiones desde el celular físico.
app.listen(PORT, '0.0.0.0', () => {
    console.log(`🚀 Servidor corriendo en puerto ${PORT}`);
    console.log(`   - Local:                http://localhost:${PORT}`);
    console.log(`   - Red (ip PC):          http://192.168.100.106:${PORT}`);
    console.log(`   - Celular (IP Celular): http://TU_IP_LOCAL:${PORT}`);
    console.log(`📡 Modo: ${process.env.NODE_ENV || 'development'}`);
    console.log(`📋 Endpoints disponibles:`);
    console.log(`   - GET /api/health`);
    console.log(`   - GET/POST /api/materiales`);
    console.log(`   - GET/POST /api/campaigns`);
    console.log(`   - GET/POST /api/donations`);
    console.log(`   - GET/POST /api/users`);
    console.log(`   - GET/POST /api/delivery-points`);
    console.log(`   - GET/POST /api/pickup-events`);
    console.log(`   - GET/POST /api/campaign-gallery`);
    console.log(`   - GET/POST /api/notifications`);

    // (nuevo) Auto-reconciliación: integra lo que quedó en Firestore durante una caída.
    setTimeout(() => {
        console.log('🔄 Auto-reconciliación Firestore → MySQL iniciada...');
        reconcileFromFirebase()
            .then((n) => console.log(`✅ Auto-reconciliación completada: ${n} registros integrados`))
            .catch(err => console.error('⚠️ Auto-reconciliación falló (no crítico, el servidor sigue activo):', err.message));
    }, 2500);
});
