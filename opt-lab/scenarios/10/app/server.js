const express = require('express');
if (process.env.APP_MODE !== 'lab') {
  console.error('FATAL: APP_MODE must be lab');
  process.exit(1);
}
const app = express();
app.get('/', (req, res) => res.json({ ok: true, service: 'env-api', mode: process.env.APP_MODE }));
app.listen(3000, '0.0.0.0', () => console.log('env-api listening'));
