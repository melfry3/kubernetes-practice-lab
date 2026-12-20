const express = require('express');
const fs = require('fs');
const app = express();
const PORT = process.env.PORT || 3000;
const FILE = '/data/message.txt';
app.get('/', (req, res) => {
  try {
    const message = fs.readFileSync(FILE, 'utf8').trim();
    res.json({ ok: true, service: 'notes-api', message });
  } catch (err) {
    res.status(500).json({ ok: false, error: 'cannot read ' + FILE });
  }
});
app.get('/health', (req, res) => res.send('ok'));
app.listen(PORT, '0.0.0.0', () => console.log('notes-api listening'));
