// BTL2 web app (part 3). Start it from the BTL2 folder with `npm start` (or `npm run dev` to restart on edits).
import express from 'express';
import sql from 'mssql';
import { fileURLToPath } from 'node:url';

const pool = await new sql.ConnectionPool({
  server: process.env.DB_SERVER ?? 'localhost',
  port: Number(process.env.DB_PORT ?? 1433),
  user: process.env.DB_USER ?? 'sa',
  password: process.env.DB_PASSWORD ?? process.env.MSSQL_SA_PASSWORD,
  database: process.env.DB_NAME ?? 'BTL2_LMS',
  options: { encrypt: true, trustServerCertificate: true }, // local SQL Server uses a self-signed certificate
}).connect();

const app = express();
app.use(express.json());
app.use(express.static(fileURLToPath(new URL('./public', import.meta.url))));

// Connection check shown on public/index.html.
app.get('/api/health', async (_req, res) => {
  const { recordset } = await pool.request().query('SELECT DB_NAME() AS database_name, @@VERSION AS version');
  res.json(recordset[0]);
});

// Messages raised with THROW/RAISERROR in procedures and triggers are sent to the page unchanged,
// so the UI can show the specific error that BTL2 parts 2.1 and 3.2 ask for.
app.use((err, _req, res, _next) => {
  res.status(err instanceof sql.RequestError ? 400 : 500).json({ error: err.message });
});

const port = Number(process.env.APP_PORT ?? 3000);
app.listen(port, () => console.log(`BTL2 app: http://localhost:${port}`));
