// db.js - Pool de conexiones a MySQL y Firebase Admin
require('dotenv').config();
const mysql = require('mysql2/promise');
const { initializeApp, cert, getApps } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');

// 1. Configuración SSL robusta para TiDB Cloud / PlanetScale / BD gestionada
const useSSL = process.env.DB_SSL === 'true' || process.env.DB_SSL === true;
const sslOptions = useSSL ? {
    ssl: {
        minVersion: 'TLSv1.2',
        rejectUnauthorized: true
    }
} : {};

// 2. Crear el pool con las opciones de SSL esparcidas (...sslOptions)
const pool = mysql.createPool({
    host: process.env.DB_HOST || 'localhost',
    port: parseInt(process.env.DB_PORT) || 3306,
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || '',
    database: process.env.DB_NAME || 'rejuega_db',
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0,
    decimalNumbers: true,
    ...sslOptions
});

// Prueba de conexión al iniciar
pool.getConnection()
    .then(conn => {
        console.log('✅ Conectado a MySQL (con SSL):', process.env.DB_NAME || 'rejuega_db');
        conn.release();
    })
    .catch(err => {
        console.error('❌ Error conectando a MySQL:', err.message);
    });

// 3. Carga defensiva de credenciales Firebase (Base64 env o archivo local)
let serviceAccount = null;

if (process.env.FIREBASE_SERVICE_ACCOUNT_B64) {
    try {
        const json = Buffer.from(
            process.env.FIREBASE_SERVICE_ACCOUNT_B64,
            'base64'
        ).toString('utf8');
        serviceAccount = JSON.parse(json);
        console.log('✅ Credencial Firebase cargada desde ENV (Base64)');
    } catch (e) {
        console.error('❌ Error al decodificar FIREBASE_SERVICE_ACCOUNT_B64:', e.message);
    }
} else if (process.env.FIREBASE_SERVICE_ACCOUNT_JSON) {
    try {
        serviceAccount = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT_JSON);
        console.log('✅ Credencial Firebase cargada desde ENV (JSON)');
    } catch (e) {
        console.error('❌ Error al parsear FIREBASE_SERVICE_ACCOUNT_JSON:', e.message);
    }
} else {
    try {
        serviceAccount = require('./firebase-service-account.json');
        console.log('✅ Credencial Firebase cargada desde archivo local');
    } catch (e) {
        console.warn('⚠️ Sin credencial Firebase (ni ENV ni archivo local). Auto-reconciliación desactivada.');
    }
}

let firestore = null;
if (serviceAccount && getApps().length === 0) {
    try {
        initializeApp({
            credential: cert(serviceAccount)
        });
        firestore = getFirestore();
        console.log('✅ Firebase Admin inicializado correctamente');
    } catch (e) {
        console.warn('⚠️ No se pudo inicializar Firebase Admin:', e.message);
    }
} else if (getApps().length > 0) {
    firestore = getFirestore();
}

module.exports = {
    pool,
    execute: pool.execute.bind(pool),
    firestore,
    isFirebaseReady: () => getApps().length > 0
};
