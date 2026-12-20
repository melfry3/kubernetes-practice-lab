const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;
const fs = require('fs');
const path = require('path');
const LOG_FILE = path.join(__dirname, 'data', 'audit.log');
fs.mkdirSync(path.dirname(LOG_FILE), { recursive: true });
fs.appendFileSync(LOG_FILE, 'started ' + new Date().toISOString() + '\n');
app.get('/', (req, res) => {
  res.json({ ok: true, service: 'audit-api', message: 'audit-api: logging to ' + LOG_FILE });
});

app.get('/health', (req, res) => res.send('ok'));

const HOST = '0.0.0.0';
app.listen(PORT, HOST, () => {
  console.log('audit-api listening on ' + HOST + ':' + PORT);
});
