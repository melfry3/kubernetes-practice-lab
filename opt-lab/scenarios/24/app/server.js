const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;

app.get('/', (req, res) => {
  res.json({ ok: true, service: 'profile-api', message: 'profile-api ready' });
});

app.get('/health', (req, res) => res.send('ok'));

const HOST = process.env.HOST || '127.0.0.1';
app.listen(PORT, HOST, () => {
  console.log('profile-api listening on ' + HOST + ':' + PORT);
});
