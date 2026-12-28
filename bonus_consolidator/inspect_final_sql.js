const fs = require('fs');

const content = fs.readFileSync('query_octubre_temporales.sql', 'utf8');
const lines = content.split('\n');

console.log('Total lines:', lines.length);
lines.forEach((l, i) => {
    if (l.includes('tbAgenteHistoricoCompleto') || l.includes('tbFCR') || l.includes('tbSkill')) {
        console.log('UNWANTED TABLE on line ' + (i+1) + ': ' + l);
    }
    if (l.includes('tbGenesysLlamadasAgenteCola30Min') || l.includes('tbTelco_ClientTransferenciaBajas') || l.includes('tbMultichannelIntegrado')) {
        console.log('CORRECT TABLE on line ' + (i+1) + ': ' + l.trim());
    }
});
