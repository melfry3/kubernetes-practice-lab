const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;
const BACKEND_URL = process.env.BACKEND_URL || 'http://localhost:4000/items';

app.get('/', async (req, res) => {
  try {
    const r = await fetch(BACKEND_URL, { signal: AbortSignal.timeout(3000) });
    const data = await r.json();
    res.json({ ok: true, service: 'frontend', items: data.items });
  } catch (err) {
    console.error('backend call to ' + BACKEND_URL + ' failed: ' + (err.cause ? err.cause.code || err.cause.message : err.message));
    res.status(502).json({ ok: false, error: 'cannot reach backend at ' + BACKEND_URL });
  }
});
app.get('/health', (req, res) => res.send('ok'));
app.listen(PORT, '0.0.0.0', () => console.log('frontend listening on 0.0.0.0:' + PORT + ', backend = ' + BACKEND_URL));
