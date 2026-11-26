// Runs BTL2/sql/*.sql against SQL Server with the settings in BTL2/.env.
//   npm run db              every sql/NN_*.sql in name order (00 drops and recreates the database)
//   npm run db -- 04 05     only files whose name starts with 04 or 05
//   npm run db -- demo      sql/demo.sql (presentation statements, prints result sets)
//   npm run test:db         all sql/test_*.sql with --continue so every suite prints its summary
// Files are split into batches on lines that contain only GO, the same way sqlcmd and SSMS do.
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import sql from 'mssql';

const sqlDir = fileURLToPath(new URL('../sql/', import.meta.url));
const rawArgs = process.argv.slice(2);
const continueOnError = rawArgs.includes('--continue');
const prefixes = rawArgs.filter((a) => a !== '--continue');
const files = readdirSync(sqlDir)
  .filter((f) => f.endsWith('.sql'))
  .filter((f) => (prefixes.length ? prefixes.some((p) => f.startsWith(p)) : /^\d\d_/.test(f)))
  .sort();
if (files.length === 0) {
  console.error(`No .sql file in ${sqlDir} matches: ${prefixes.join(' ') || 'NN_*.sql'}`);
  process.exit(1);
}

const pool = await new sql.ConnectionPool({
  server: process.env.DB_SERVER ?? 'localhost',
  port: Number(process.env.DB_PORT ?? 1433),
  user: process.env.DB_USER ?? 'sa',
  password: process.env.DB_PASSWORD ?? process.env.MSSQL_SA_PASSWORD,
  database: 'master',
  pool: { min: 1, max: 1 }, // a single connection, so USE <db> and #temp tables carry over across batches
  options: { encrypt: true, trustServerCertificate: true }, // local SQL Server uses a self-signed certificate
}).connect();

const failedFiles = [];

for (const file of files) {
  const batches = splitBatches(readFileSync(join(sqlDir, file), 'utf8').replace(/^\uFEFF/, ''));
  console.log(`== ${file} (${batches.length} batch${batches.length === 1 ? '' : 'es'})`);
  for (const { text, line } of batches) {
    const request = pool.request();
    // PRINT and RAISERROR severity <= 10; 5701 is the "Changed database context" notice after every USE.
    request.on('info', (msg) => msg.number !== 5701 && console.log(`   ${msg.message}`));
    try {
      const result = await request.batch(text);
      for (const rows of result.recordsets ?? []) if (rows.length) console.table(rows);
    } catch (err) {
      const where = err.procName ? ` (in ${err.procName}, line ${err.lineNumber})` : '';
      const at = err.lineNumber && !err.procName ? line + err.lineNumber - 1 : line;
      console.error(`\nERROR ${file}:${at}${where}\n  Msg ${err.number ?? '?'}: ${err.message}`);
      failedFiles.push(file);
      if (!continueOnError) {
        await pool.close();
        process.exit(1);
      }
      break;
    }
  }
}

await pool.close();
if (failedFiles.length > 0) {
  console.error(`\nFailed (${failedFiles.length}/${files.length}): ${failedFiles.join(', ')}`);
  process.exit(1);
}
console.log('Done.');

function splitBatches(text) {
  const batches = [];
  let buffer = [];
  let start = 1;
  text.split(/\r?\n/).forEach((lineText, i) => {
    if (/^\s*GO\s*(--.*)?$/i.test(lineText)) {
      if (buffer.join('').trim()) batches.push({ text: buffer.join('\n'), line: start });
      buffer = [];
      start = i + 2;
    } else {
      buffer.push(lineText);
    }
  });
  if (buffer.join('').trim()) batches.push({ text: buffer.join('\n'), line: start });
  return batches;
}
