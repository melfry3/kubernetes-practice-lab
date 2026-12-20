const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;

// Upstream inventory service, from the ConfigMap (env var UPSTREAM_URL)
console.log('pricing-api starting, UPSTREAM_URL=' + process.env.UPSTREAM_URL);
const upstream = new URL(process.env.UPSTREAM_URL);

app.get('/', async (req, res) => {
  try {
    const r = await fetch(upstream, { signal: AbortSignal.timeout(3000) });
    const data = await r.json();
    res.json({ ok: true, service: 'pricing-api', priced: data.items.map((i) => ({ item: i, price: 9.99 })) });
  } catch (err) {
    console.error('call to ' + upstream.href + ' failed: ' + (err.cause ? err.cause.code || err.cause.message : err.message));
    res.status(502).json({ ok: false, error: 'cannot reach upstream at ' + upstream.href });
  }
});
app.get('/health', (req, res) => res.send('ok'));
app.listen(PORT, '0.0.0.0', () => console.log('pricing-api listening on 0.0.0.0:' + PORT + ', upstream ' + upstream.href));
