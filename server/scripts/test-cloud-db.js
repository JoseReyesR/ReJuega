// (nuevo) Verifica conexión a la BD en la nube con las mismas variables que usará Render.
const mysql = require('mysql2/promise');

(async () => {
  const conn = await mysql.createConnection({
    host: process.env.DB_HOST,
    port: Number(process.env.DB_PORT || 4000),
    user: process.env.DB_USER,
    password: process.env.DB_PASSWORD,
    database: process.env.DB_NAME || 'rejuega_db',
    ssl: { minVersion: 'TLSv1.2' },
  });

  const [tables] = await conn.query('SHOW TABLES');
  const [mats] = await conn.query('SELECT COUNT(*) AS c FROM materials');
  const [users] = await conn.query('SELECT COUNT(*) AS c FROM users');

  console.log('✅ Conectado a:', process.env.DB_HOST);
  console.log('📋 Tablas:', tables.length);
  console.log('🧸 Materiales:', mats[0].c, '(esperado 7)');
  console.log('👤 Usuarios:', users[0].c, '(esperado 8)');

  await conn.end();
})().catch((e) => {
  console.error('❌ Error de conexión:', e.message);
  process.exit(1);
});
