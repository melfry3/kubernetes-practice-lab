const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;
const GREETING = process.env.GREETING;
if (!GREETING) {
  console.error('FATAL: missing required configuration value GREETING');
  process.exit(1);
}
app.get('/', (req, res) => {
  res.json({ ok: true, service: 'greeting-api', message: GREETING });
});

app.get('/health', (req, res) => res.send('ok'));

const HOST = '0.0.0.0';
app.listen(PORT, HOST, () => {
  console.log('greeting-api listening on ' + HOST + ':' + PORT);
});
