const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;
const API_KEY = process.env.API_KEY;
if (!API_KEY) { console.error('FATAL: API_KEY not set'); process.exit(1); }
app.get('/', (req, res) => {
  res.json({ ok: true, service: 'payments-api', message: 'payments-api: key loaded (' + API_KEY.length + ' chars)' });
});

app.get('/health', (req, res) => res.send('ok'));

const HOST = '0.0.0.0';
app.listen(PORT, HOST, () => {
  console.log('payments-api listening on ' + HOST + ':' + PORT);
});
