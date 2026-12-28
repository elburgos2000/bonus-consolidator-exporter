const fs = require('fs');
const path = require('path');

const filePath = 'C:\\Users\\YOUR_USER\\.gemini\\antigravity\\scratch\\exportador Consolidador BonusEngine\\query_octubre_final.sql';
const currentQuery = fs.readFileSync(filePath, 'utf8');

const targetSplit = '-- =========================================================================================\r\n-- 6. FUSI';
const altTargetSplit = '-- =========================================================================================\n-- 6. FUSI';

let splitIdx = currentQuery.indexOf(targetSplit);
if (splitIdx === -1) splitIdx = currentQuery.indexOf(altTargetSplit);

if (splitIdx === -1) {
    console.error('Could not find split index!');
    process.exit(1);
}

const topPart = currentQuery.substring(0, splitIdx);

const salesBlock = `-- =========================================================================================
-- 6. EXTRACCIÓN DE KPIS DE VENTAS
-- =========================================================================================

-- 6.1 MOVIMIENTOS OT COLOR (Ventas Amarillo, Azul, Verde, Fuera de Ingenio)
CTE_Ventas_Movimientos AS (
    SELECT 
        LOWER(LTRIM(RTRIM(A.[NUM_OT_PADRE_LOGIN]))) AS Usuario,
        NULLIF(SUM(CASE WHEN A.NBA_TYPE LIKE '%IGUAL%' AND A.NBA_TYPE_ING LIKE '%IGUAL%' AND A.COLOR_CALIDUS = 'AMARILLO' THEN 1 ELSE 0 END), 0) AS Ventas_Amarillo_Igual,
        NULLIF(SUM(CASE WHEN A.NBA_TYPE LIKE '%IGUAL%' AND A.NBA_TYPE_ING LIKE '%IGUAL%' AND A.COLOR_CALIDUS = 'AZUL' THEN 1 ELSE 0 END), 0) AS Ventas_Azul_Igual,
        NULLIF(SUM(CASE WHEN (A.NBA_TYPE LIKE '%IGUAL%' OR A.NBA_TYPE LIKE '%SVA%') AND A.NBA_TYPE_ING LIKE '%IGUAL%' AND A.COLOR_CALIDUS = 'VERDE' THEN 1 ELSE 0 END), 0) AS Ventas_Verde_Igual,
        NULLIF(SUM(CASE WHEN A.NBA_TYPE LIKE '%SVA%' AND A.ING_ACEPTA = 0 AND A.COLOR_CALIDUS = 'VERDE' THEN 1 ELSE 0 END), 0) AS Ventas_Fuera_Ingenio_Verde_SVA
    FROM [Kestrel Telecom].[dbo].[tbMovimientosOTColor] AS A WITH(NOLOCK)
    WHERE A.NUM_OT_PADRE_FI >= @BeginPeriod AND A.NUM_OT_PADRE_FI < @NextDayAfterEnd
      AND A.SFID LIKE '%DTUAT%'
    GROUP BY LOWER(LTRIM(RTRIM(A.[NUM_OT_PADRE_LOGIN])))
),

-- 6.2 BLINDAJES (Descuento)
CTE_Ventas_Blindajes AS (
    SELECT 
        LOWER(LTRIM(RTRIM(A.[usuario_creador]))) AS Usuario,
        COUNT(1) AS Blindajes_VDF
    FROM [Kestrel Telecom].[dbo].[tbMassBlindajes] AS A WITH(NOLOCK)
    WHERE A.SFID LIKE '%DTUAT%'
      AND A.Tipo_Blindaje = 'DESCUENTO'
      AND A.fecha_ins >= @BeginPeriod AND A.fecha_ins < @NextDayAfterEnd
    GROUP BY LOWER(LTRIM(RTRIM(A.[usuario_creador])))
),

-- 6.3 NETAS (Fijo, Móvil, Altas TV, Canjes, Migración pre a pos, TV Bares, Pack TV Dazn)
CTE_Ventas_Netas AS (
    SELECT 
        LOWER(LTRIM(RTRIM(A.[Login]))) AS Usuario,
        NULLIF(SUM(CASE WHEN A.Tipo IN ('NEBA','FIBRA') THEN 1 ELSE 0 END), 0) AS Ventas_Fijo_Color,
        NULLIF(SUM(CASE WHEN A.Tipo IN ('VOZ') THEN 1 ELSE 0 END), 0) AS Ventas_Color_Movil,
        NULLIF(SUM(CASE WHEN A.Tipo IN ('TV','TV Paquete') AND A.subtipo = 'Alta' AND A.Plan_tarifa NOT LIKE '%Dazn%' THEN 1 ELSE 0 END), 0) AS Ventas_Color_Altas_TV,
        NULLIF(SUM(CASE WHEN A.Tipo IN ('CANJES POS') THEN 1 ELSE 0 END), 0) AS Ventas_Color_Canje,
        NULLIF(SUM(CASE WHEN A.Tipo IN ('MIGRASV') THEN 1 ELSE 0 END), 0) AS Ventas_Color_Migracion,
        NULLIF(SUM(CASE WHEN A.Tipo IN ('Horeca') THEN 1 ELSE 0 END), 0) AS Ventas_Color_TV_Bares,
        NULLIF(SUM(CASE WHEN A.Plan_tarifa LIKE '%Dazn%' THEN 1 ELSE 0 END), 0) AS Venta_TV_Pack
    FROM [Kestrel Telecom].[dbo].[tbMassNetas] AS A WITH(NOLOCK)
    WHERE A.Sfid LIKE '%DTUAT%'
      AND TRY_CAST(A.Fecha_ins AS DATE) BETWEEN @BeginPeriod AND @EndPeriod
    GROUP BY LOWER(LTRIM(RTRIM(A.[Login])))
),

-- =========================================================================================
-- 7. FUSIÓN FINAL (HeadCount como Tabla Principal)
-- =========================================================================================
CTE_Mapeo_Base AS (
    SELECT 
        hc.IdCCMS,
        hc.[Split],
        ll.TotalContestadas AS Llamadas_Contestadas,
        fcr.FCR7D_VDF,
        fcr.FCR_SIN_COLA_FACTURA_VDF,
        fcr.FCR7D_COLA_FACTURA_VDF,
        fcr.FCR_COLA_Soho_VDF,
        fcr.FCR_COLA_EASY_VDF,
        fcr.FCR_COLA_Logistica_VDF,
        
        -- TX_VDF
        CASE 
            WHEN ISNULL(ll.TotalContestadas, 0) = 0 THEN NULL 
            ELSE ISNULL(tr.TotalTransferidas, 0) / ll.TotalContestadas 
        END AS TX_Obtenido,
        
        -- ABS Ácido
        CASE 
            WHEN ad.ABS_ACIDO_Bruto > 1.00 THEN 1.00 
            ELSE ad.ABS_ACIDO_Bruto 
        END AS ABS_Acido,
        
        -- Delta Directo de la Tabla Oficial
        dlt.Delta_VDF,

        -- IMPROCEDENCIA DEL FO AL BO
        imp.IMP_Obtenido,

        -- KPIS DE VENTAS: tbMovimientosOTColor
        vm.Ventas_Amarillo_Igual,
        vm.Ventas_Azul_Igual,
        vm.Ventas_Verde_Igual,
        vm.Ventas_Fuera_Ingenio_Verde_SVA,

        -- KPIS DE VENTAS: tbMassBlindajes
        vb.Blindajes_VDF,

        -- KPIS DE VENTAS: tbMassNetas
        vn.Ventas_Fijo_Color,
        vn.Ventas_Color_Movil,
        vn.Ventas_Color_Altas_TV,
        vn.Ventas_Color_Canje,
        vn.Ventas_Color_Migracion,
        vn.Ventas_Color_TV_Bares,
        vn.Venta_TV_Pack

    FROM CTE_HeadCount hc
    LEFT JOIN CTE_Llamadas ll ON hc.IdCCMS = ll.IdCCMS
    LEFT JOIN CTE_Transferidas tr ON hc.IdCCMS = tr.IdCCMS  
    LEFT JOIN CTE_FCR fcr ON hc.IdCCMS = fcr.IdCCMS
    LEFT JOIN CTE_Adherencia ad ON CAST(hc.IdCCMS AS VARCHAR(50)) = CAST(ad.IdCCMS AS VARCHAR(50))
    LEFT JOIN CTE_Delta dlt ON LOWER(LTRIM(RTRIM(hc.Usuario))) = dlt.Usuario
    LEFT JOIN CTE_Improcedencia imp ON CAST(hc.IdCCMS AS VARCHAR(50)) = CAST(imp.IdCCMS AS VARCHAR(50))
    LEFT JOIN CTE_Ventas_Movimientos vm ON LOWER(LTRIM(RTRIM(hc.Usuario))) = vm.Usuario
    LEFT JOIN CTE_Ventas_Blindajes vb ON LOWER(LTRIM(RTRIM(hc.Usuario))) = vb.Usuario
    LEFT JOIN CTE_Ventas_Netas vn ON LOWER(LTRIM(RTRIM(hc.Usuario))) = vn.Usuario
)

-- =========================================================================================
-- 8. DESPIVOTAR
-- =========================================================================================
SELECT 
    @BeginPeriod AS BeginPeriod,
    @EndPeriod AS EndPeriod,
    'NovaCore BPO' AS Country,
    'OffShore' AS Market,
    'Kestrel Telecom' AS Client,
    'MASS UNIT_A' AS LobName,
    M.[Split] AS SubLobName,
    CAST(M.IdCCMS AS BIGINT) AS CcmsID, 
    KpiName,
    Score
FROM CTE_Mapeo_Base M
CROSS APPLY (
    VALUES 
        ('% ABS _Acido_VDF', ABS_Acido),
        ('FCR_SIN_COLA_FACTURA_VDF', FCR_SIN_COLA_FACTURA_VDF),
        ('FCR7D_COLA FACTURA_VDF', FCR7D_COLA_FACTURA_VDF),
        ('Delta_VDF', Delta_VDF),
        ('Llamadas Contestadas_VDF', Llamadas_Contestadas),
        ('FCR_COLA_Soho_VDF', FCR_COLA_Soho_VDF),
        ('FCR__COLA_EASY_VDF', FCR_COLA_EASY_VDF),
        ('FCR7D_VDF', FCR7D_VDF),
        ('FCR__COLA_Logistica_VDF', FCR_COLA_Logistica_VDF),
        ('TX_VDF', TX_Obtenido),
        ('IMPROCEDENCIA DEL FO AL BO_VDF', IMP_Obtenido),

        -- KPIS DE VENTAS
        ('Ventas Amarillo x Igual a igual_VDF', CAST(Ventas_Amarillo_Igual AS DECIMAL(18,4))),
        ('Ventas Azul x Igual a igual_VDF', CAST(Ventas_Azul_Igual AS DECIMAL(18,4))),
        ('Ventas Verde x Igual a igual_VDF', CAST(Ventas_Verde_Igual AS DECIMAL(18,4))),
        ('VENTAS FUERA DE INGENIO VERDE SVA s_VDF', CAST(Ventas_Fuera_Ingenio_Verde_SVA AS DECIMAL(18,4))),
        ('Blindajes_VDF', CAST(Blindajes_VDF AS DECIMAL(18,4))),
        ('Ventas Fijo x Color_VDF', CAST(Ventas_Fijo_Color AS DECIMAL(18,4))),
        ('Ventas Color x Movil _VDF', CAST(Ventas_Color_Movil AS DECIMAL(18,4))),
        ('Ventas Color x Altas de TV_VDF', CAST(Ventas_Color_Altas_TV AS DECIMAL(18,4))),
        ('Ventas Color x Canje_VDF', CAST(Ventas_Color_Canje AS DECIMAL(18,4))),
        ('Ventas Color x Migración pre a pos_VDF', CAST(Ventas_Color_Migracion AS DECIMAL(18,4))),
        ('Ventas Color x TV Bares_VDF', CAST(Ventas_Color_TV_Bares AS DECIMAL(18,4))),
        ('Venta_TV Pack_VDF', CAST(Venta_TV_Pack AS DECIMAL(18,4)))
) AS Unpivoted(KpiName, Score)
WHERE Score IS NOT NULL;
`;

const fullQuery = topPart + salesBlock;
fs.writeFileSync(filePath, fullQuery, 'utf8');

console.log('Successfully written! File size:', fs.statSync(filePath).size);

const openParen = (fullQuery.match(/\(/g) || []).length;
const closeParen = (fullQuery.match(/\)/g) || []).length;
console.log('Parentheses balance:', { openParen, closeParen, balanced: openParen === closeParen });

const ctes = fullQuery.match(/CTE_[A-Za-z0-9_]+(?=\s+AS\s*\()/g);
console.log('Total CTEs:', ctes.length, ctes);
