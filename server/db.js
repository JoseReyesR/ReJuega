// db.js - Pool de conexiones a MySQL y Firebase Admin
require('dotenv').config();
const mysql = require('mysql2/promise');
const { initializeApp, cert, getApps } = require('firebase-admin/app');
const { getFirestore } = require('firebase-admin/firestore');
const serviceAccount = require('./firebase-service-account.json');

// (modificado) Soporte SSL opcional para BD gestionada (TiDB) vía DB_SSL=true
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
    ...(process.env.DB_SSL === 'true'
        ? { ssl: { minVersion: 'TLSv1.2' } }
        : {}),
});

// Prueba de conexión al iniciar
pool.getConnection()
    .then(conn => {
        console.log('✅ Conectado a MySQL:', process.env.DB_NAME || 'rejuega_db');
        conn.release();
    })
    .catch(err => {
        console.error('❌ Error conectando a MySQL:', err.message);
    });

// (nuevo) Firebase Admin para escribir en Firestore desde el servidor.
if (!getApps().length) {
    initializeApp({
        credential: cert(serviceAccount)
    });
}
const firestore = getFirestore();

module.exports = { pool, execute: pool.execute.bind(pool), firestore };
