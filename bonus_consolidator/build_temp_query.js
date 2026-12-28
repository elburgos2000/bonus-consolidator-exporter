const fs = require('fs');

const adhBlock = fs.readFileSync('octubre_adherencia.sql', 'utf8').trim();
const impBlock = fs.readFileSync('octubre_improcedencia.sql', 'utf8').trim();

const sql = `USE Kestrel Telecom;
SET LANGUAGE SPANISH;
SET NOCOUNT ON;

-- =========================================================================================
-- PARAMETROS DE FECHA (OCTUBRE 2026)
-- =========================================================================================
DECLARE @BeginPeriod DATE = '2026-10-01'; 
DECLARE @EndPeriod DATE = '2026-10-31'; 
DECLARE @NextDayAfterEnd DATE = DATEADD(DAY, 1, @EndPeriod);

-- =========================================================================================
-- LIMPIEZA PREVENTIVA DE TABLAS TEMPORALES
-- =========================================================================================
IF OBJECT_ID('tempdb..#TempHeadCount') IS NOT NULL DROP TABLE #TempHeadCount;
IF OBJECT_ID('tempdb..#TempAdherencia') IS NOT NULL DROP TABLE #TempAdherencia;
IF OBJECT_ID('tempdb..#TempImprocedencia') IS NOT NULL DROP TABLE #TempImprocedencia;
IF OBJECT_ID('tempdb..#TempLlamadas') IS NOT NULL DROP TABLE #TempLlamadas;
IF OBJECT_ID('tempdb..#TempTransferidas') IS NOT NULL DROP TABLE #TempTransferidas;
IF OBJECT_ID('tempdb..#TempFCR') IS NOT NULL DROP TABLE #TempFCR;
IF OBJECT_ID('tempdb..#TempMovimientosOT') IS NOT NULL DROP TABLE #TempMovimientosOT;
IF OBJECT_ID('tempdb..#TempVentasBlindajes') IS NOT NULL DROP TABLE #TempVentasBlindajes;
IF OBJECT_ID('tempdb..#TempVentasNetas') IS NOT NULL DROP TABLE #TempVentasNetas;
IF OBJECT_ID('tempdb..#TempMapeoBase') IS NOT NULL DROP TABLE #TempMapeoBase;

-- =========================================================================================
-- 1. TABLA TEMPORAL: HEADCOUNT OFICIAL CONSOLIDADO
-- =========================================================================================
SELECT 
    LOWER(LTRIM(RTRIM([Usuario]))) AS Usuario, 
    CASE 
        WHEN [Acm] = 'Ops_Member_1274' AND [Coordinador] = 'Ops_Member_1287' THEN 'Ops_Member_979'
        ELSE [Split] 
    END AS [Split], 
    CAST([IdCCMS] AS BIGINT) AS IdCCMS, 
    [SkillFinal] 
INTO #TempHeadCount
FROM [Kestrel Telecom].[dbo].[tbHeadCountBOMass] WITH(NOLOCK)
WHERE [Mes] = '2026M10' 
  AND (
      [Acm] IN ('Ops_Member_1221', 'Ops_Member_1221', 'Ops_Member_1246', 'Ops_Member_1260', 'Ops_Member_1248', 'Ops_Member_1274', 'Ops_Member_1245')
      OR IdCCMS = 5177528
      OR Usuario = 'jcalde86'
  );

CREATE CLUSTERED INDEX CIX_TempHC ON #TempHeadCount(IdCCMS);
CREATE NONCLUSTERED INDEX NIX_TempHC_Usuario ON #TempHeadCount(Usuario);

-- =========================================================================================
-- 2. TABLA TEMPORAL: ADHERENCIA (% ABS ACIDO) (600 Asesores)
-- =========================================================================================
SELECT 
    CAST(IdCCMS AS BIGINT) AS IdCCMS, 
    CAST(ABS_ACIDO_Bruto AS DECIMAL(10,4)) AS ABS_ACIDO_Bruto
INTO #TempAdherencia
FROM (
    VALUES 
${adhBlock}
) AS T(IdCCMS, ABS_ACIDO_Bruto);

CREATE CLUSTERED INDEX CIX_TempAdh ON #TempAdherencia(IdCCMS);

-- =========================================================================================
-- 3. TABLA TEMPORAL: IMPROCEDENCIA FO AL BO (418 Asesores)
-- =========================================================================================
SELECT 
    CAST(IdCCMS AS BIGINT) AS IdCCMS, 
    Usuario, 
    CAST(IMP_Valor AS DECIMAL(10,4)) AS IMP_Obtenido
INTO #TempImprocedencia
FROM (
    VALUES 
${impBlock}
) AS T(IdCCMS, Usuario, IMP_Valor);

CREATE CLUSTERED INDEX CIX_TempImp ON #TempImprocedencia(IdCCMS);

-- =========================================================================================
-- 5. TABLA TEMPORAL: LLAMADAS CONTESTADAS (Genesys + Casos Gestionados)
-- =========================================================================================
WITH CTE_Llamadas_Genesys AS (
    SELECT
        b.IdCCMS,
        SUM(a.contestadas) AS TotalContestadas
    FROM [WFM CMS].[dbo].[tbGenesysLlamadasAgenteCola30Min] a WITH(NOLOCK)
    INNER JOIN #TempHeadCount b ON a.Agente = b.Usuario
    WHERE a.Fecha >= @BeginPeriod AND a.Fecha < @NextDayAfterEnd
      AND a.Cola IN (
          'VQ_CBU_NLM_Mass_General_THub', 'VQ_CBU_NLM_Mass_Factura_THub', 'VQ_CBU_NLM_Mass_Easy_THub',
          'VQ_CBU_NLM_Piloto_Cobros_THub', 'VQ_CBU_NLM_Mass_OTT_General_THub', 'VQ_SACP_Soho_BajoV_THub',
          'VQ_CBU_NLM_Canjes_THub', 'VQ_CBU_NLM_Mass_General_TPer'
      )
    GROUP BY b.IdCCMS
),
CTE_Llamadas_Casos AS (
    SELECT 
        b.IdCCMS,
        COUNT(1) AS TotalContestadas
    FROM (
        SELECT 
            numeroTicket, 
            CAST(entryTime AS DATE) AS Fecha, 
            usuario
        FROM [Kestrel Telecom].[dbo].[tbCasosGestionadosMass] WITH(NOLOCK)
        WHERE entryTime >= @BeginPeriod AND entryTime < @NextDayAfterEnd
          AND usuario IN ('dleurov', 'jlealhe1', 'lgamboa8', 'lpradar')
        GROUP BY 
            numeroTicket, 
            CAST(entryTime AS DATE), 
            usuario
    ) AS a
    INNER JOIN #TempHeadCount b ON a.usuario = b.Usuario
    GROUP BY b.IdCCMS
)
SELECT 
    IdCCMS, 
    SUM(TotalContestadas) AS TotalContestadas
INTO #TempLlamadas
FROM (
    SELECT IdCCMS, TotalContestadas FROM CTE_Llamadas_Genesys
    UNION ALL
    SELECT IdCCMS, TotalContestadas FROM CTE_Llamadas_Casos
) AS U
GROUP BY IdCCMS;

CREATE CLUSTERED INDEX CIX_TempLL ON #TempLlamadas(IdCCMS);

-- =========================================================================================
-- 6. TABLA TEMPORAL: TRANSFERENCIAS
-- =========================================================================================
SELECT 
    b.IdCCMS,
    COUNT(*) * 1.0 AS TotalTransferidas
INTO #TempTransferidas
FROM [Kestrel Telecom].[dbo].[tbTelco_ClientTransferenciaBajas] a WITH(NOLOCK)
INNER JOIN #TempHeadCount b ON a.LoginOrigen = b.Usuario
WHERE a.InicioLlamada >= @BeginPeriod AND a.InicioLlamada < @NextDayAfterEnd
  AND a.Tipo = 'Transfer'
  AND a.ColaOrigen IN (
      'CBU_NLM_Mass_General_THub', 'CBU_NLM_Mass_Factura_THub', 'CBU_NLM_Mass_Easy_THub',
      'CBU_NLM_Piloto_Cobros_THub', 'CBU_NLM_Mass_OTT_General_THub', 'CBU_SACP_Soho_BajoV_THub',
      'CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_TPer' 
  )
GROUP BY b.IdCCMS;

CREATE CLUSTERED INDEX CIX_TempTr ON #TempTransferidas(IdCCMS);

-- =========================================================================================
-- 7. TABLA TEMPORAL: FCR POR COLAS
-- =========================================================================================
SELECT 
    b.IdCCMS,
    
    -- FCR7D_VDF (General todas las colas)
    (1.0 - SUM(CASE 
        WHEN a.Cola IN ('CBU_NLM_Mass_General_THub','CBU_NLM_Mass_Factura_THub','CBU_NLM_Mass_Easy_THub','CBU_NLM_Piloto_Cobros_THub','CBU_NLM_Mass_OTT_General_THub','CBU_SACP_Soho_BajoV_THub','CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_TPer') THEN a.Rellviidmulti 
        ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE 
        WHEN a.Cola IN ('CBU_NLM_Mass_General_THub','CBU_NLM_Mass_Factura_THub','CBU_NLM_Mass_Easy_THub','CBU_NLM_Piloto_Cobros_THub','CBU_NLM_Mass_OTT_General_THub','CBU_SACP_Soho_BajoV_THub','CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_TPer') THEN a.Llamadasmulti 
        ELSE 0 END), 0)) AS FCR7D_VDF,
    
    -- FCR_COLA_Soho_VDF (Cola específica Soho)
    (1.0 - SUM(CASE WHEN a.Cola = 'CBU_SACP_Soho_BajoV_THub' THEN a.Rellviidmulti ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN a.Cola = 'CBU_SACP_Soho_BajoV_THub' THEN a.Llamadasmulti ELSE 0 END), 0)) AS FCR_COLA_Soho_VDF,
        
    -- FCR7D_COLA FACTURA_VDF (Cola específica Factura)
    (1.0 - SUM(CASE WHEN a.Cola = 'CBU_NLM_Mass_Factura_THub' THEN a.Rellviidmulti ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN a.Cola = 'CBU_NLM_Mass_Factura_THub' THEN a.Llamadasmulti ELSE 0 END), 0)) AS FCR7D_COLA_FACTURA_VDF,
     
    -- FCR_SIN_COLA_FACTURA_VDF (Todas excepto Factura)
    (1.0 - SUM(CASE WHEN a.Cola <> 'CBU_NLM_Mass_Factura_THub' AND a.Cola IN ('CBU_NLM_Mass_General_THub','CBU_NLM_Mass_Easy_THub','CBU_NLM_Piloto_Cobros_THub','CBU_NLM_Mass_OTT_General_THub','CBU_SACP_Soho_BajoV_THub','CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_TPer') THEN a.Rellviidmulti ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN a.Cola <> 'CBU_NLM_Mass_Factura_THub' AND a.Cola IN ('CBU_NLM_Mass_General_THub','CBU_NLM_Mass_Easy_THub','CBU_NLM_Piloto_Cobros_THub','CBU_NLM_Mass_OTT_General_THub','CBU_SACP_Soho_BajoV_THub','CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_TPer') THEN a.Llamadasmulti ELSE 0 END), 0)) AS FCR_SIN_COLA_FACTURA_VDF,

    -- FCR__COLA_EASY_VDF (Cola específica Easy)
    (1.0 - SUM(CASE WHEN a.Cola = 'CBU_NLM_Mass_Easy_THub' THEN a.Rellviidmulti ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN a.Cola = 'CBU_NLM_Mass_Easy_THub' THEN a.Llamadasmulti ELSE 0 END), 0)) AS FCR_COLA_EASY_VDF,
     
    -- FCR__COLA_Logistica_VDF (Cola específica Canjes / Logística)
    (1.0 - SUM(CASE WHEN a.Cola = 'CBU_NLM_Canjes_THub' THEN a.Rellviidmulti ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN a.Cola = 'CBU_NLM_Canjes_THub' THEN a.Llamadasmulti ELSE 0 END), 0)) AS FCR_COLA_Logistica_VDF,

    -- FCR__COLA_GENERAL_VDF (Cola específica General)
    (1.0 - SUM(CASE WHEN a.Cola = 'CBU_NLM_Mass_General_THub' THEN a.Rellviidmulti ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN a.Cola = 'CBU_NLM_Mass_General_THub' THEN a.Llamadasmulti ELSE 0 END), 0)) AS FCR_COLA_GENERAL_VDF
INTO #TempFCR
FROM [Kestrel Telecom].[dbo].[tbMultichannelIntegrado] a WITH(NOLOCK)
INNER JOIN #TempHeadCount b ON a.Agente = b.Usuario
WHERE a.Creationdate >= @BeginPeriod AND a.Creationdate < @NextDayAfterEnd
GROUP BY b.IdCCMS;

CREATE CLUSTERED INDEX CIX_TempFCR ON #TempFCR(IdCCMS);

-- =========================================================================================
-- 7. TABLA TEMPORAL: MOVIMIENTOS OT COLOR (DELTA Y VENTAS)
-- =========================================================================================
SELECT 
    LOWER(LTRIM(RTRIM(A.[NUM_OT_PADRE_LOGIN]))) AS Usuario,
    AVG(CASE WHEN A.NBA_TYPE LIKE '%IGUAL%' THEN A.DELTA END) AS Delta_VDF,
    NULLIF(SUM(CASE WHEN A.NBA_TYPE LIKE '%IGUAL%' AND A.NBA_TYPE_ING LIKE '%IGUAL%' AND A.COLOR_CALIDUS = 'AMARILLO' THEN 1 ELSE 0 END), 0) AS Ventas_Amarillo_Igual,
    NULLIF(SUM(CASE WHEN A.NBA_TYPE LIKE '%IGUAL%' AND A.NBA_TYPE_ING LIKE '%IGUAL%' AND A.COLOR_CALIDUS = 'AZUL' THEN 1 ELSE 0 END), 0) AS Ventas_Azul_Igual,
    NULLIF(SUM(CASE WHEN A.NBA_TYPE LIKE '%IGUAL%' AND A.NBA_TYPE_ING LIKE '%IGUAL%' AND A.COLOR_CALIDUS = 'VERDE' THEN 1 ELSE 0 END), 0) AS Ventas_Verde_Igual,
    NULLIF(SUM(CASE WHEN A.NBA_TYPE LIKE '%SVA%' AND A.ING_ACEPTA = 0 AND A.COLOR_CALIDUS = 'VERDE' THEN 1 ELSE 0 END), 0) AS Ventas_Fuera_Ingenio_Verde_SVA
INTO #TempMovimientosOT
FROM [Kestrel Telecom].[dbo].[tbMovimientosOTColor] AS A WITH(NOLOCK)
WHERE A.NUM_OT_PADRE_FI >= @BeginPeriod AND A.NUM_OT_PADRE_FI < @NextDayAfterEnd
  AND A.SFID LIKE '%DTUAT%'
GROUP BY LOWER(LTRIM(RTRIM(A.[NUM_OT_PADRE_LOGIN])));

CREATE CLUSTERED INDEX CIX_TempOT ON #TempMovimientosOT(Usuario);

-- =========================================================================================
-- 9. TABLA TEMPORAL: VENTAS BLINDAJES (Descuento)
-- =========================================================================================
SELECT 
    LOWER(LTRIM(RTRIM(A.[usuario_creador]))) AS Usuario,
    COUNT(1) AS Blindajes_VDF
INTO #TempVentasBlindajes
FROM [Kestrel Telecom].[dbo].[tbMassBlindajes] AS A WITH(NOLOCK)
WHERE A.SFID LIKE '%DTUAT%'
  AND A.Tipo_Blindaje = 'DESCUENTO'
  AND A.fecha_ins >= @BeginPeriod AND A.fecha_ins < @NextDayAfterEnd
GROUP BY LOWER(LTRIM(RTRIM(A.[usuario_creador])));

CREATE CLUSTERED INDEX CIX_TempVB ON #TempVentasBlindajes(Usuario);

-- =========================================================================================
-- 10. TABLA TEMPORAL: VENTAS NETAS
-- =========================================================================================
SELECT 
    LOWER(LTRIM(RTRIM(A.[Login]))) AS Usuario,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('NEBA', 'FIBRA') THEN 1 ELSE 0 END), 0) AS Ventas_Fijo_Color,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('VOZ') THEN 1 ELSE 0 END), 0) AS Ventas_Color_Movil,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('TV', 'TV Paquete') AND A.Subtipo = 'Alta' AND A.Plan_tarifa NOT LIKE '%Dazn%' THEN 1 ELSE 0 END), 0) AS Ventas_Color_Altas_TV,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('CANJES POS') THEN 1 ELSE 0 END), 0) AS Ventas_Color_Canje,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('MIGRASV') THEN 1 ELSE 0 END), 0) AS Ventas_Color_Migracion,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('Horeca') THEN 1 ELSE 0 END), 0) AS Ventas_Color_TV_Bares,
    NULLIF(SUM(CASE WHEN A.Plan_tarifa LIKE '%Dazn%' THEN 1 ELSE 0 END), 0) AS Venta_TV_Pack
INTO #TempVentasNetas
FROM [Kestrel Telecom].[dbo].[tbMassNetas] AS A WITH(NOLOCK)
WHERE A.Fecha_ins >= @BeginPeriod AND A.Fecha_ins < @NextDayAfterEnd
  AND A.Sfid LIKE '%DTUAT%'
GROUP BY LOWER(LTRIM(RTRIM(A.[Login])));

CREATE CLUSTERED INDEX CIX_TempVN ON #TempVentasNetas(Usuario);

-- =========================================================================================
-- 11. TABLA TEMPORAL: FUSIÓN FINAL (HeadCount como Base)
-- =========================================================================================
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
    fcr.FCR_COLA_GENERAL_VDF,
    
    -- TX_VDF
    CASE 
        WHEN ISNULL(ll.TotalContestadas, 0) = 0 THEN NULL 
        ELSE CAST(ISNULL(tr.TotalTransferidas, 0) AS DECIMAL(18,4)) / CAST(ll.TotalContestadas AS DECIMAL(18,4)) 
    END AS TX_Obtenido,
    
    -- ABS Ácido
    CASE 
        WHEN ad.ABS_ACIDO_Bruto > 1.00 THEN 1.00 
        ELSE ad.ABS_ACIDO_Bruto 
    END AS ABS_Acido,
    
    -- Delta
    mot.Delta_VDF,

    -- IMPROCEDENCIA
    imp.IMP_Obtenido,

    -- VENTAS: tbMovimientosOTColor
    mot.Ventas_Amarillo_Igual,
    mot.Ventas_Azul_Igual,
    mot.Ventas_Verde_Igual,
    mot.Ventas_Fuera_Ingenio_Verde_SVA,

    -- VENTAS: tbMassBlindajes
    vb.Blindajes_VDF,

    -- VENTAS: tbMassNetas
    vn.Ventas_Fijo_Color,
    vn.Ventas_Color_Movil,
    vn.Ventas_Color_Altas_TV,
    vn.Ventas_Color_Canje,
    vn.Ventas_Color_Migracion,
    vn.Ventas_Color_TV_Bares,
    vn.Venta_TV_Pack

INTO #TempMapeoBase
FROM #TempHeadCount hc
LEFT JOIN #TempLlamadas ll ON hc.IdCCMS = ll.IdCCMS
LEFT JOIN #TempTransferidas tr ON hc.IdCCMS = tr.IdCCMS  
LEFT JOIN #TempFCR fcr ON hc.IdCCMS = fcr.IdCCMS
LEFT JOIN #TempAdherencia ad ON hc.IdCCMS = ad.IdCCMS
LEFT JOIN #TempImprocedencia imp ON hc.IdCCMS = imp.IdCCMS
LEFT JOIN #TempMovimientosOT mot ON hc.Usuario = mot.Usuario
LEFT JOIN #TempVentasBlindajes vb ON hc.Usuario = vb.Usuario
LEFT JOIN #TempVentasNetas vn ON hc.Usuario = vn.Usuario;

CREATE CLUSTERED INDEX CIX_TempMB ON #TempMapeoBase(IdCCMS);

-- =========================================================================================
-- 12. DESPIVOTAR Y GENERAR REPORTE FINAL CONSOLIDADO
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
FROM #TempMapeoBase M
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
        ('FCR__COLA_GENERAL_VDF', FCR_COLA_GENERAL_VDF),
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

const outputPath = 'query_octubre_temporales.sql';
fs.writeFileSync(outputPath, sql, 'utf8');

console.log('Saved successfully!');
console.log('Size:', fs.statSync(outputPath).size);

const openParen = (sql.match(/\(/g) || []).length;
const closeParen = (sql.match(/\)/g) || []).length;
console.log('Parentheses balance:', { openParen, closeParen, balanced: openParen === closeParen });
