// Shared SQL Server connection pool for BTL2 web app.
import sql from 'mssql';

export const pool = await new sql.ConnectionPool({
  server: process.env.DB_SERVER ?? 'localhost',
  port: Number(process.env.DB_PORT ?? 1433),
  user: process.env.DB_USER ?? 'sa',
  password: process.env.DB_PASSWORD ?? process.env.MSSQL_SA_PASSWORD,
  database: process.env.DB_NAME ?? 'BTL2_LMS',
  options: { encrypt: true, trustServerCertificate: true }, // local SQL Server uses a self-signed certificate
}).connect();

pool.on('error', (err) => {
  console.error('[SQL Pool Error]', err);
});

export { sql };
