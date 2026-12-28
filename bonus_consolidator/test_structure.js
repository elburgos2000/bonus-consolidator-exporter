const fs = require('fs');
const content = fs.readFileSync('query_octubre_temporales.sql', 'utf8');

const tables = [
    '#TempHeadCount',
    '#TempAdherencia',
    '#TempImprocedencia',
    '#TempLlamadas',
    '#TempTransferidas',
    '#TempFCR',
    '#TempMovimientosOT',
    '#TempVentasBlindajes',
    '#TempVentasNetas',
    '#TempMapeoBase'
];

console.log('--- Verifying Tables Existence ---');
tables.forEach(t => {
    const hasDrop = content.includes(`DROP TABLE ${t};`);
    const hasInto = content.includes(`INTO ${t}`);
    console.log(`${t}: drop=${hasDrop}, into=${hasInto}`);
});

console.log('\n--- Verifying Movimientos OT ---');
console.log('Has Delta_VDF:', content.includes('AVG(CASE WHEN A.NBA_TYPE LIKE \'%IGUAL%\' THEN A.DELTA END) AS Delta_VDF'));
console.log('Has Amarillo:', content.includes("A.COLOR_CALIDUS = 'AMARILLO' THEN 1 ELSE 0 END), 0) AS Ventas_Amarillo_Igual"));
console.log('Has Azul:', content.includes("A.COLOR_CALIDUS = 'AZUL' THEN 1 ELSE 0 END), 0) AS Ventas_Azul_Igual"));
console.log('Has Verde clean:', content.includes("A.NBA_TYPE LIKE '%IGUAL%' AND A.NBA_TYPE_ING LIKE '%IGUAL%' AND A.COLOR_CALIDUS = 'VERDE' THEN 1 ELSE 0 END), 0) AS Ventas_Verde_Igual"));
console.log('No SVA in Verde:', !content.includes("OR A.NBA_TYPE LIKE '%SVA%') AND A.NBA_TYPE_ING LIKE '%IGUAL%' AND A.COLOR_CALIDUS = 'VERDE'"));
console.log('Has SVA Fuera Ingenio:', content.includes("A.NBA_TYPE LIKE '%SVA%' AND A.ING_ACEPTA = 0 AND A.COLOR_CALIDUS = 'VERDE' THEN 1 ELSE 0 END), 0) AS Ventas_Fuera_Ingenio_Verde_SVA"));

console.log('\n--- Verifying Netas ---');
console.log('Has Horeca (Bares):', content.includes("A.Tipo IN ('Horeca') THEN 1 ELSE 0 END), 0) AS Ventas_Color_TV_Bares"));
console.log('Has Dazn (TV Pack):', content.includes("A.Plan_tarifa LIKE '%Dazn%' THEN 1 ELSE 0 END), 0) AS Venta_TV_Pack"));
console.log('Has Altas TV:', content.includes("A.Tipo IN ('TV', 'TV Paquete') AND A.Subtipo = 'Alta' AND A.Plan_tarifa NOT LIKE '%Dazn%'"));

console.log('\n--- Verifying FCR ---');
console.log('Has FCR General:', content.includes('FCR_COLA_GENERAL_VDF'));

console.log('\n--- Verifying Unpivot ---');
console.log('Has all 24 KPIs in unpivot:');
const kpis = [
    '% ABS _Acido_VDF',
    'FCR_SIN_COLA_FACTURA_VDF',
    'FCR7D_COLA FACTURA_VDF',
    'Delta_VDF',
    'Llamadas Contestadas_VDF',
    'FCR_COLA_Soho_VDF',
    'FCR__COLA_EASY_VDF',
    'FCR7D_VDF',
    'FCR__COLA_Logistica_VDF',
    'FCR__COLA_GENERAL_VDF',
    'TX_VDF',
    'IMPROCEDENCIA DEL FO AL BO_VDF',
    'Ventas Amarillo x Igual a igual_VDF',
    'Ventas Azul x Igual a igual_VDF',
    'Ventas Verde x Igual a igual_VDF',
    'VENTAS FUERA DE INGENIO VERDE SVA s_VDF',
    'Blindajes_VDF',
    'Ventas Fijo x Color_VDF',
    'Ventas Color x Movil _VDF',
    'Ventas Color x Altas de TV_VDF',
    'Ventas Color x Canje_VDF',
    'Ventas Color x Migración pre a pos_VDF',
    'Ventas Color x TV Bares_VDF',
    'Venta_TV Pack_VDF'
];
kpis.forEach(k => {
    if (!content.includes(`('${k}'`)) {
        console.log('MISSING KPI:', k);
    }
});
console.log('Done verifying!');
