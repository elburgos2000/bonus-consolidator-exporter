const fs = require('fs');

const content = fs.readFileSync('C:\\Users\\YOUR_USER\\.gemini\\antigravity\\brain\\2127604d-dbb6-4dae-80f1-a437c09b8879\\scratch\\last_user_prompt.txt', 'utf8');

const adhIdx = content.indexOf('OM\tOAM\tSUPERVISOR\tBMS ID\tCE\t% ABS | ÁCIDO');
const impIdx = content.indexOf('IMPROCEDENCIA DEL FO AL BO_VDF');
const adhSection = content.substring(adhIdx, impIdx);
const impSection = content.substring(impIdx);

// 1. Process Adherencia
const adhLines = adhSection.split(/\r?\n/).slice(1);
const adhValues = [];
for (const line of adhLines) {
    const parts = line.split(/\t+/);
    if (parts.length >= 6) {
        const idStr = parts[3].trim();
        const pctStr = parts[5].trim().replace('%', '').replace(',', '.');
        if (/^\d+$/.test(idStr) && !isNaN(parseFloat(pctStr))) {
            const id = parseInt(idStr, 10);
            const pct = (parseFloat(pctStr) / 100).toFixed(4);
            adhValues.push('(' + id + ', ' + pct + ')');
        }
    }
}
console.log('Adherencia values count:', adhValues.length);

// 2. Process Improcedencia (only filled IDCCMS)
const impLines = impSection.split(/\r?\n/);
const impValues = [];
for (const line of impLines) {
    if (line.includes('ACM\tCoordinador') || line.includes('IMPROCEDENCIA') || line.includes('los agentes') || line.includes('esta vez')) continue;
    const parts = line.split(/\t/);
    if (parts.length >= 5) {
        const [acm, coord, idccms, creador, total] = parts.map(s => s.trim());
        if (idccms && creador) {
            const id = parseInt(idccms, 10);
            const pct = (parseFloat(total.replace('%', '').replace(',', '.')) / 100).toFixed(4);
            const user = creador.toLowerCase();
            impValues.push('(' + id + ", '" + user + "', " + pct + ')');
        }
    }
}
console.log('Improcedencia values count:', impValues.length);

// Format into chunks
function chunkify(arr, size = 4) {
    const chunks = [];
    for (let i = 0; i < arr.length; i += size) {
        chunks.push('        ' + arr.slice(i, i + size).join(', '));
    }
    return chunks.join(',\n');
}

fs.writeFileSync('C:\\Users\\YOUR_USER\\.gemini\\antigravity\\scratch\\exportador Consolidador BonusEngine\\octubre_adherencia.sql', chunkify(adhValues, 4), 'utf8');
fs.writeFileSync('C:\\Users\\YOUR_USER\\.gemini\\antigravity\\scratch\\exportador Consolidador BonusEngine\\octubre_improcedencia.sql', chunkify(impValues, 3), 'utf8');
console.log('Saved SQL files successfully!');
