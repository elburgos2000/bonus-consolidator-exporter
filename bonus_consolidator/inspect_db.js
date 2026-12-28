const fs = require('fs');

const dbPath = '..\\Proyecto BonusEngine\\webapp\\data\\database.json';
const data = JSON.parse(fs.readFileSync(dbPath, 'utf8'));

console.log(JSON.stringify(data['UNIT_A Peru New Hire'].agentes[2], null, 2));
