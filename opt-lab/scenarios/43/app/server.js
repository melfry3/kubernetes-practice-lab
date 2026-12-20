const express = require('express');
const app = express();
const PORT = process.env.PORT || 3000;
const TEAM = process.env.TEAM_NAME;
if (!TEAM) { console.error('FATAL: TEAM_NAME is not set'); process.exit(1); }
app.get('/', (req, res) => {
  res.json({ ok: true, service: 'tasks-api', message: 'tasks-api: ' + TEAM + ' board online' });
});

app.get('/health', (req, res) => res.send('ok'));

const HOST = '0.0.0.0';
app.listen(PORT, HOST, () => {
  console.log('tasks-api listening on ' + HOST + ':' + PORT);
});
