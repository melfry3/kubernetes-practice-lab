const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;
// Warm the report cache at startup (about 96 MB)
console.log('warming report cache...');
const cache = Buffer.alloc(96 * 1024 * 1024, 1);
console.log('cache ready');
app.get('/', (req, res) => {
  res.json({ ok: true, service: 'report-api', message: 'report-api: cache warm, ' + cache.length / (1024 * 1024) + ' MB' });
});

app.get('/health', (req, res) => res.send('ok'));

const HOST = '0.0.0.0';
app.listen(PORT, HOST, () => {
  console.log('report-api listening on ' + HOST + ':' + PORT);
});
