require('http').createServer((req, res) => {
  res.end('blocked');
}).listen(8080, '0.0.0.0');
