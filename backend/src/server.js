const app = require('./app');
const { port } = require('./config');

app.listen(port, () => console.log(`StayEase API listening on http://localhost:${port}`));
