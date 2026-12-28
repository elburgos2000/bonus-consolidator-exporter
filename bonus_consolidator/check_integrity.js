const fs = require('fs');
const content = fs.readFileSync('query_octubre_temporales.sql', 'utf8');

// Check for any references to ColaAgrupada
console.log('Contains ColaAgrupada:', content.includes('ColaAgrupada'));

// Check for any invalid dlt prefix
console.log('Contains dlt.:', content.includes('dlt.'));

// Check for any invalid vm prefix
console.log('Contains vm.:', content.includes('vm.'));

// Check for any invalid column references in CTE_Llamadas_Genesys
const genesysMatch = content.match(/CTE_Llamadas_Genesys AS \([\s\S]*?\n\)/);
if (genesysMatch) {
    console.log('\nCTE_Llamadas_Genesys definition:');
    console.log(genesysMatch[0]);
}

// Check CTE_Casos_Gestionados
const casosMatch = content.match(/CTE_Llamadas_Casos AS \([\s\S]*?\n\)/);
if (casosMatch) {
    console.log('\nCTE_Llamadas_Casos definition:');
    console.log(casosMatch[0]);
}

// Check Transferidas
const transMatch = content.match(/-- 6\. TABLA TEMPORAL: TRANSFERENCIAS[\s\S]*?CREATE CLUSTERED INDEX/);
if (transMatch) {
    console.log('\nTransferidas definition:');
    console.log(transMatch[0]);
}

console.log('\nAll checks complete!');
