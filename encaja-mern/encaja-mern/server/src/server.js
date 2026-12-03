const path = require('path');
const { execFileSync } = require('child_process');
const mongoose = require('mongoose');
const cron = require('node-cron');
const config = require('./config');
const app = require('./app');
const { scrapearTodo } = require('./services/scraper/runner');

// Base de datos:
//  - MONGO_URI (ej. MongoDB Atlas): datos PERMANENTES; usuarios y progreso sobreviven a reinicios.
//  - MONGO_EMBEBIDO=true: la API levanta su propio MongoDB dentro del servidor (sin cuentas externas);
//    los datos se BORRAN cuando el servidor se reinicia. Solo para demos o pruebas.
async function prepararBaseDeDatos() {
  if (process.env.MONGO_EMBEBIDO === 'true') {
    const { MongoMemoryServer } = require('mongodb-memory-server');
    const mongo = await MongoMemoryServer.create({
      instance: { dbName: 'encaja', args: ['--wiredTigerCacheSizeGB', '0.25'] },
    });
    config.mongoUri = mongo.getUri('encaja');
    process.env.MONGO_URI = config.mongoUri;
    console.log('MongoDB embebido iniciado (los datos se borran al reiniciar)');
  }
  // Carga carreras, administrador y ofertas de muestra en cualquier base. Es idempotente:
  // solo inserta lo que falta ($setOnInsert) y nunca borra ni modifica usuarios existentes.
  execFileSync(process.execPath, [path.join(__dirname, 'seed.js')], { stdio: 'inherit', env: process.env });
}

(async () => {
  await prepararBaseDeDatos();
  await mongoose.connect(config.mongoUri);
  console.log('MongoDB conectado');
  if (config.scrapingCron && cron.validate(config.scrapingCron)) {
    cron.schedule(config.scrapingCron, () => scrapearTodo().catch((e) => console.error('Scraping programado falló:', e.message)));
    console.log(`Scraping programado: ${config.scrapingCron}`);
  }
  app.listen(config.port, () => console.log(`API de Encaja en http://localhost:${config.port}`));
})().catch((e) => { console.error(e); process.exit(1); });
