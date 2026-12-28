const fs = require('fs');

const content = fs.readFileSync('step_561_content.txt', 'utf8');
const adhIdx = content.indexOf('OM\tOAM\tSUPERVISOR\tBMS ID\tCE\t% ABS | ÁCIDO');
const adhLines = content.substring(adhIdx).split(/\r?\n/).slice(1);

const adhValues = [];
const seenIds = new Set();
for (const line of adhLines) {
    const parts = line.split(/\t+/);
    if (parts.length >= 6) {
        const idStr = parts[3].trim();
        const pctStr = parts[5].trim().replace('%', '').replace(',', '.');
        if (/^\d+$/.test(idStr) && !isNaN(parseFloat(pctStr))) {
            const id = parseInt(idStr, 10);
            const pct = (parseFloat(pctStr) / 100).toFixed(4);
            if (!seenIds.has(id)) {
                seenIds.add(id);
                adhValues.push('(' + id + ', ' + pct + ')');
            }
        }
    }
}

console.log('Processed Adherencia records:', adhValues.length);

function chunkify(arr, size = 4) {
    const chunks = [];
    for (let i = 0; i < arr.length; i += size) {
        chunks.push('        ' + arr.slice(i, i + size).join(', '));
    }
    return chunks.join(',\n');
}

fs.writeFileSync('octubre_adherencia.sql', chunkify(adhValues, 4), 'utf8');
console.log('octubre_adherencia.sql updated successfully!');
