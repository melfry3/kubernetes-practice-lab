const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;

app.get('/', (req, res) => {
  res.json({ ok: true, service: 'inventory', message: 'inventory ok' });
});

app.get('/health', (req, res) => res.send('ok'));

app.get('/items', (req, res) => res.json({ items: ['widget', 'gadget', 'gizmo'] }));
const HOST = '0.0.0.0';
app.listen(PORT, HOST, () => {
  console.log('backend listening on ' + HOST + ':' + PORT);
});
