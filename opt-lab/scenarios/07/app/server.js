const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;

app.get('/', (req, res) => {
  res.json({ ok: true, service: 'metrics-api', message: 'metrics-api collecting' });
});

app.get('/health', (req, res) => res.send('ok'));

const HOST = '0.0.0.0';
app.listen(PORT, HOST, () => {
  console.log('metrics-api listening on ' + HOST + ':' + PORT);
});
