const express = require('express');
if (!process.env.API_TOKEN) {
  console.error('FATAL: missing API_TOKEN');
  process.exit(1);
}
const app = express();
app.get('/', (req, res) => res.json({ ok: true, service: 'docker-logs' }));
app.listen(3000, '0.0.0.0', () => console.log('docker-logs listening'));
