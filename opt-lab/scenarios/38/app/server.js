const express = require('express');
const fs = require('fs');
const app = express();
app.get('/', (req, res) => {
  try {
    const cfg = JSON.parse(fs.readFileSync('/etc/settings/app.json', 'utf8'));
    res.json({ ok: true, service: 'settings-api', message: cfg.message });
  } catch (err) {
    res.status(500).json({ ok: false, error: 'cannot read /etc/settings/app.json' });
  }
});
app.get('/health', (req, res) => res.send('ok'));
app.listen(3000, '0.0.0.0', () => console.log('settings-api listening'));
