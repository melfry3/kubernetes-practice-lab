const express = require('express');
const app = express();
const PORT = process.env.PORT || 8080;
app.get('/', (req, res) => {
  res.json({ ok: true, service: 'port-api', message: 'listening on 8080' });
});
app.listen(PORT, '0.0.0.0', () => console.log('port-api on ' + PORT));
