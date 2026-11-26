// BTL2 web app (part 3). Start it from the BTL2 folder with `npm start` (or `npm run dev` to restart on edits).
import express from 'express';
import { fileURLToPath } from 'node:url';
import { pool, sql } from './db.js';
import coursesSearchRouter from './routes/courses_search.js';
import coursesCrudRouter from './routes/courses_crud.js';
import analyticsRouter from './routes/analytics.js';

const app = express();
app.use(express.json());
app.use(express.static(fileURLToPath(new URL('./public', import.meta.url))));

// Connection check shown on public/index.html.
app.get('/api/health', async (_req, res) => {
  const { recordset } = await pool.request().query('SELECT DB_NAME() AS database_name, @@VERSION AS version');
  res.json(recordset[0]);
});

// Single-owner modular routers (3.2 search, Nghiêm: 3.1 CRUD/checklist, Bảo: 3.3 stats/student/cert).
app.use('/api', coursesSearchRouter);
app.use('/api', coursesCrudRouter);
app.use('/api', analyticsRouter);

// Business errors (THROW >= 50000 and CHECK/FK/UNIQUE 547/2601/2627) return HTTP 400 with the exact message;
// malformed JSON returns HTTP 400; unexpected server/SQL bugs return HTTP 500 without leaking internals.
const CLIENT_SQL_ERRORS = new Set([547, 2601, 2627]);

app.use((err, _req, res, _next) => {
  if (err instanceof SyntaxError && err.status === 400 && 'body' in err) {
    return res.status(400).json({ error: 'Dữ liệu JSON gửi lên không hợp lệ.' });
  }
  if (err instanceof sql.RequestError) {
    const chain = [...(err.precedingErrors ?? []), err];
    const businessErr = chain.find((e) => typeof e.number === 'number' && e.number >= 50000);
    if (businessErr) {
      return res.status(400).json({ error: businessErr.message, code: businessErr.number });
    }
    const constraintErr = chain.find((e) => typeof e.number === 'number' && CLIENT_SQL_ERRORS.has(e.number));
    if (constraintErr) {
      return res.status(400).json({ error: constraintErr.message, code: constraintErr.number });
    }
    console.error('[Unexpected SQL Error]', err);
    return res.status(500).json({ error: 'Lỗi truy vấn cơ sở dữ liệu nội bộ.' });
  }
  console.error('[Unexpected App Error]', err);
  return res.status(500).json({ error: 'Lỗi hệ thống máy chủ.' });
});

const port = Number(process.env.APP_PORT ?? 3000);
app.listen(port, () => console.log(`BTL2 app: http://localhost:${port}`));
