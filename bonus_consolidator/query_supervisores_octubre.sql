USE Kestrel Telecom;
SET NOCOUNT ON;
SET DATEFORMAT ymd;

-- =========================================================================================
-- PARAMETROS DE FECHA (OCTUBRE 2026)
-- =========================================================================================
DECLARE @BeginPeriod DATE = '2026-10-01'; 
DECLARE @EndPeriod DATE = '2026-10-31'; 
DECLARE @FechaCarga DATE = '2026-10-01';
DECLARE @NextDayAfterEnd DATE = DATEADD(DAY, 1, @EndPeriod);

-- =========================================================================================
-- LIMPIEZA PREVENTIVA DE TABLAS TEMPORALES EN TEMPDB
-- =========================================================================================
IF OBJECT_ID('tempdb..#TempCoordinadores_SupV2') IS NOT NULL DROP TABLE #TempCoordinadores_SupV2;
IF OBJECT_ID('tempdb..#TempHeadCount_SupV2') IS NOT NULL DROP TABLE #TempHeadCount_SupV2;
IF OBJECT_ID('tempdb..#TempLlamadas_SupV2') IS NOT NULL DROP TABLE #TempLlamadas_SupV2;
IF OBJECT_ID('tempdb..#TempTransferencias_SupV2') IS NOT NULL DROP TABLE #TempTransferencias_SupV2;
IF OBJECT_ID('tempdb..#TempFCR_SupV2') IS NOT NULL DROP TABLE #TempFCR_SupV2;
IF OBJECT_ID('tempdb..#TempNPS_SupV2') IS NOT NULL DROP TABLE #TempNPS_SupV2;
IF OBJECT_ID('tempdb..#TempABS_Acido_SupV2') IS NOT NULL DROP TABLE #TempABS_Acido_SupV2;
IF OBJECT_ID('tempdb..#TempImprocedencia_SupV2') IS NOT NULL DROP TABLE #TempImprocedencia_SupV2;

-- =========================================================================================
-- 1. TABLA TEMPORAL: MAESTRO DE SUPERVISORES (30 COORDINADORES OFICIALES)
-- =========================================================================================
SELECT CAST(IdCCMS AS INT) AS IdCCMS_Coord, Supervisor
INTO #TempCoordinadores_SupV2
FROM (VALUES
    (55619775, 'Ops_Member_1228'),
    (5902634,  'Ops_Member_1287'),
    (805792,   'Ops_Member_1247'),
    (974229,   'Ops_Member_1215'),
    (5666855,  'Ops_Member_1254'),
    (5173665,  'Ops_Member_1194'),
    (3013743,  'Ops_Member_1272'),
    (4512000,  'Ops_Member_1183'),
    (5223150,  'Ops_Member_1214'),
    (5352555,  'Ops_Member_1177'),
    (4997505,  'Ops_Member_1263'),
    (3025689,  'Ops_Member_1277'),
    (1990839,  'Ops_Member_1253'),
    (6006832,  'Ops_Member_1283'),
    (2363021,  'Ops_Member_1219'),
    (4331113,  'Ops_Member_1258'),
    (622158,   'Ops_Member_1265'),
    (2318268,  'Ops_Member_1243'),
    (814532,   'Ops_Member_1266'),
    (1405684,  'Ops_Member_1284'),
    (3349497,  'Ops_Member_1220'),
    (1970486,  'Ops_Member_1190'),
    (3143051,  'Ops_Member_1140'),
    (4792434,  'Ops_Member_1242'),
    (4618385,  'Ops_Member_1213'),
    (1859670,  'Ops_Member_1212'),
    (3195323,  'Ops_Member_1204'),
    (5276398,  'Ops_Member_1261'),
    (1753151,  'Ops_Member_1223'),
    (3186943,  'Ops_Member_1244')
) AS T(IdCCMS, Supervisor);

-- =========================================================================================
-- 2. TABLA TEMPORAL: HEADCOUNT MATERIALIZADO Y DESDUPLICADO
-- =========================================================================================
SELECT
    CAST(Id_Ccms AS INT) AS Id_Ccms,
    LTRIM(RTRIM(Usuario)) AS Usuario,
    Coordinador,
    Acm,
    [Split],
    CoordinadorLimpio
INTO #TempHeadCount_SupV2
FROM (
    SELECT
        TRY_CAST(Id_Ccms AS INT) AS Id_Ccms,
        Usuario,
        Coordinador,
        Acm,
        [Split],
        CASE 
            WHEN Coordinador LIKE '%Karol%venda%' THEN 'Ops_Member_1220'
            WHEN Coordinador LIKE '%Michell%Paez%' THEN 'Ops_Member_1263'
            WHEN Coordinador LIKE '%Angie%Calderon%' THEN 'Ops_Member_1223'
            WHEN Coordinador LIKE '%Reynaldo%Nari%' THEN 'Ops_Member_1204'
            WHEN Coordinador LIKE '%Angie%Mart%' THEN 'Ops_Member_1228'
            WHEN Coordinador LIKE '%Lucely%Boh%' THEN 'Ops_Member_1190'
            WHEN Coordinador LIKE '%Roxi%Orta%' THEN 'Ops_Member_1287'
            ELSE TRANSLATE(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE(Coordinador, CHAR(160), ' '), '   ', ' '), '  ', ' '))), 'áéíóúÁÉÍÓÚñÑ', 'aeiouAEIOUnN')
        END AS CoordinadorLimpio,
        ROW_NUMBER() OVER(PARTITION BY Id_Ccms ORDER BY (SELECT NULL)) AS rn
    FROM [Kestrel Telecom].[dbo].[tbHeadCountMass] WITH (NOLOCK)
    WHERE fechacarga = @FechaCarga
      AND [Acm] IN (
          'Ops_Member_1221', 'Ops_Member_1221', 'Ops_Member_1246', 'Ops_Member_1260', 
          'Ops_Member_1248', 'Ops_Member_1274', 'Ops_Member_1245', 'Ops_Member_1197', 'Ops_Member_1225'
      )
) AS BaseHC
WHERE rn = 1
  AND Id_Ccms IS NOT NULL
  AND CoordinadorLimpio IN (SELECT Supervisor FROM #TempCoordinadores_SupV2);

CREATE NONCLUSTERED INDEX IX_TempHC_Usuario ON #TempHeadCount_SupV2 (Usuario) INCLUDE (Id_Ccms, CoordinadorLimpio);
CREATE NONCLUSTERED INDEX IX_TempHC_IdCcms ON #TempHeadCount_SupV2 (Id_Ccms) INCLUDE (CoordinadorLimpio);

-- =========================================================================================
-- 3. TABLA TEMPORAL: LLAMADAS Y AHT_IN
-- =========================================================================================
SELECT
    b.Id_Ccms,
    b.CoordinadorLimpio,
    SUM(g.Contestadas) AS Atendidas,
    CAST(SUM(ISNULL(g.[AHT], 0) * ISNULL(g.Contestadas, 0)) * 1.0 / NULLIF(SUM(g.Contestadas), 0) AS DECIMAL(18,6)) AS AHT_IN
INTO #TempLlamadas_SupV2
FROM [WFM CMS].[dbo].[tbGenesysLlamadasAgenteCola30Min] g WITH(NOLOCK)
INNER JOIN #TempHeadCount_SupV2 b ON g.Agente = b.Usuario
WHERE g.Fecha >= @BeginPeriod AND g.Fecha < @NextDayAfterEnd
  AND g.Cola IN (
      'VQ_CBU_NLM_Mass_General_THub', 'VQ_CBU_NLM_Mass_Factura_THub', 'VQ_CBU_NLM_Mass_Easy_THub',
      'VQ_CBU_NLM_Piloto_Cobros_THub', 'VQ_CBU_NLM_Mass_OTT_General_THub', 'VQ_CBU_SACP_Soho_BajoV_THub',
      'VQ_CBU_NLM_Canjes_THub', 'VQ_CBU_NLM_Mass_General_TPer'
  )
GROUP BY b.Id_Ccms, b.CoordinadorLimpio;

-- =========================================================================================
-- 4. TABLA TEMPORAL: TRANSFERENCIAS
-- =========================================================================================
SELECT
    b.Id_Ccms,
    COUNT(*) * 1.0 AS TotalTransferias
INTO #TempTransferencias_SupV2
FROM [Kestrel Telecom].[dbo].[tbTelco_ClientTransferenciaBajas] a WITH(NOLOCK)
INNER JOIN #TempHeadCount_SupV2 b ON a.LoginOrigen = b.Usuario
WHERE a.InicioLlamada >= @BeginPeriod AND a.InicioLlamada < @NextDayAfterEnd
  AND a.Tipo = 'Transfer'
  AND a.ColaOrigen IN (
      'CBU_NLM_Mass_General_THub', 'CBU_NLM_Mass_Factura_THub', 'CBU_NLM_Mass_Easy_THub',
      'CBU_NLM_Piloto_Cobros_THub', 'CBU_NLM_Mass_OTT_General_THub', 'CBU_SACP_Soho_BajoV_THub',
      'CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_TPer' 
  )
GROUP BY b.Id_Ccms;

-- =========================================================================================
-- 5. TABLA TEMPORAL: FCR POR COLAS ESPECÍFICAS Y GENERAL A NIVEL SUPERVISOR
-- =========================================================================================
SELECT
    CoordinadorLimpio,
    
    -- FCR7D_VDF (General todas las colas del equipo)
    (1.0 - SUM(ISNULL(Rellviidmulti, 0)) * 1.0 / NULLIF(SUM(ISNULL(Llamadasmulti, 0)), 0)) AS FCR7D_VDF,
    
    -- FCR_COLA_Soho_VDF (Cola específica Soho)
    (1.0 - SUM(CASE WHEN Cola = 'CBU_SACP_Soho_BajoV_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN Cola = 'CBU_SACP_Soho_BajoV_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)) AS FCR_COLA_Soho_VDF,

    -- FCR7D_COLA FACTURA_VDF (Cola específica Factura)
    (1.0 - SUM(CASE WHEN Cola = 'CBU_NLM_Mass_Factura_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN Cola = 'CBU_NLM_Mass_Factura_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)) AS FCR7D_COLA_FACTURA_VDF,

    -- FCR__COLA_EASY_VDF (Cola específica Easy)
    (1.0 - SUM(CASE WHEN Cola = 'CBU_NLM_Mass_Easy_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN Cola = 'CBU_NLM_Mass_Easy_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)) AS FCR_COLA_EASY_VDF,

    -- FCR__COLA_Logistica_VDF (Ops_Member_1187: Cola Canjes / Logística y Cola General)
    (1.0 - SUM(CASE WHEN Cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_THub') THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN Cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_THub') THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)) AS FCR_COLA_Logistica_VDF,

    -- FCR__COLA_GENERAL_VDF (Cola específica General)
    (1.0 - SUM(CASE WHEN Cola = 'CBU_NLM_Mass_General_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN Cola = 'CBU_NLM_Mass_General_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)) AS FCR_COLA_GENERAL_VDF
INTO #TempFCR_SupV2
FROM (
    SELECT 
        CASE 
            WHEN [Coordinador] LIKE '%Karol%venda%' THEN 'Ops_Member_1220'
            WHEN [Coordinador] LIKE '%Michell%Paez%' THEN 'Ops_Member_1263'
            WHEN [Coordinador] LIKE '%Angie%Calderon%' THEN 'Ops_Member_1223'
            WHEN [Coordinador] LIKE '%Reynaldo%Nari%' THEN 'Ops_Member_1204'
            WHEN [Coordinador] LIKE '%Angie%Mart%' THEN 'Ops_Member_1228'
            WHEN [Coordinador] LIKE '%Lucely%Boh%' THEN 'Ops_Member_1190'
            WHEN [Coordinador] LIKE '%Roxi%Orta%' THEN 'Ops_Member_1287'
            ELSE TRANSLATE(LTRIM(RTRIM(REPLACE(REPLACE(REPLACE([Coordinador], CHAR(160), ' '), '   ', ' '), '  ', ' '))), 'áéíóúÁÉÍÓÚñÑ', 'aeiouAEIOUnN')
        END AS CoordinadorLimpio,
        Cola,
        Llamadasmulti,
        Rellviidmulti
    FROM [Kestrel Telecom].[dbo].[vwTelco_ClientMultichannelIntegrado] WITH(NOLOCK)
    WHERE TRY_CAST(Fecha AS DATE) >= @BeginPeriod AND TRY_CAST(Fecha AS DATE) < @NextDayAfterEnd
      AND Estado = 'Cerrado'
      AND Cola IN (
          'CBU_NLM_Canjes_THub', 
          'CBU_NLM_Mass_Easy_THub', 
          'CBU_NLM_Mass_Factura_THub', 
          'CBU_NLM_Mass_General_THub', 
          'CBU_NLM_Mass_OTT_General_THub', 
          'CBU_SACP_Soho_BajoV_THub',
          'CBU_NLM_Piloto_Cobros_THub',
          'CBU_NLM_Mass_General_TPer'
      )
      AND Acm IN (
          'Ops_Member_1221', 'Ops_Member_1221', 'Ops_Member_1246', 'Ops_Member_1260', 
          'Ops_Member_1248', 'Ops_Member_1274', 'Ops_Member_1245', 'Ops_Member_1197', 'Ops_Member_1225'
      )
      AND Coordinador IS NOT NULL
) AS BaseFCR
GROUP BY CoordinadorLimpio;

-- =========================================================================================
-- 6. TABLA TEMPORAL: NPS DEDUPLICADO
-- =========================================================================================
SELECT 
    b.Id_Ccms,
    CAST((SUM(CASE WHEN n.VF_NUMERO >= 9 THEN 1 ELSE 0 END) - 
          (SUM(CASE WHEN n.VF_NUMERO BETWEEN 0 AND 3 THEN 1 ELSE 0 END) + SUM(CASE WHEN n.VF_NUMERO BETWEEN 4 AND 6 THEN 1 ELSE 0 END))) * 1.0 / 
          NULLIF(COUNT(n.login), 0) AS DECIMAL(18,6)) AS NPS_Pct
INTO #TempNPS_SupV2
FROM (
    SELECT [login], [VF_NUMERO],
           ROW_NUMBER() OVER (
               PARTITION BY ([login] + CONVERT(VARCHAR(8), [fecha], 112)) 
               ORDER BY [Timestamp] DESC
           ) AS Fila_Duplicada
    FROM [Kestrel Telecom].[dbo].[tbTelco_ClientNPS] WITH (NOLOCK)
    WHERE TRY_CAST([fecha] AS DATE) >= @BeginPeriod AND TRY_CAST([fecha] AS DATE) < @NextDayAfterEnd
) n
INNER JOIN #TempHeadCount_SupV2 b ON n.login = b.Usuario
WHERE n.Fila_Duplicada = 1
GROUP BY b.Id_Ccms;

-- =========================================================================================
-- 7. TABLA TEMPORAL: ABS ACIDO (Asignación manual a nivel Supervisor mediante IdCCMS_Coord)
-- =========================================================================================
SELECT 
    IdCCMS_Coord,
    CAST(ABS_ACIDO_Bruto AS DECIMAL(10,4)) AS ABS_ACIDO_Bruto
INTO #TempABS_Acido_SupV2
FROM (
    VALUES 
        (4512000,  0.1419), -- Ops_Member_1183
        (5223150,  0.1909), -- Ops_Member_1214
        (5352555,  0.1831), -- Ops_Member_1177
        (3025689,  0.1916), -- Ops_Member_1277
        (4997505,  0.1820), -- Ops_Member_1263
        (5276398,  0.1354), -- Ops_Member_1261
        (2318268,  0.1231), -- Ops_Member_1243
        (1990839,  0.1395), -- Ops_Member_1253
        (6006832,  0.2285), -- Ops_Member_1283
        (2363021,  0.1019), -- Ops_Member_1219
        (622158,   0.1273), -- Ops_Member_1265
        (3186943,  0.2230), -- Ops_Member_1244
        (1753151,  0.2076), -- Ops_Member_1223
        (814532,   0.2767), -- Ops_Member_1266
        (1405684,  0.1998), -- Ops_Member_1284
        (3349497,  0.1234), -- Ops_Member_1220
        (1970486,  0.2070), -- Ops_Member_1190
        (4331113,  0.1614), -- Ops_Member_1258
        (974229,   0.2306), -- Ops_Member_1215
        (5173665,  0.1926), -- Ops_Member_1194
        (55619775, 0.2688), -- Ops_Member_1228
        (5902634,  0.0807), -- Ops_Member_1287
        (805792,   0.1900), -- Ops_Member_1247
        (5666855,  0.1728), -- Ops_Member_1254
        (3013743,  0.2043), -- Ops_Member_1272
        (3143051,  0.1323), -- Ops_Member_1140
        (4792434,  0.2015), -- Ops_Member_1242
        (4618385,  0.2288), -- Ops_Member_1213
        (1859670,  0.1534), -- Ops_Member_1212
        (3195323,  0.1566)  -- Ops_Member_1204
) AS T(IdCCMS_Coord, ABS_ACIDO_Bruto);

-- =========================================================================================
-- 8. TABLA TEMPORAL: IMPROCEDENCIA FO AL BO A NIVEL SUPERVISOR
-- =========================================================================================
SELECT 
    Supervisor,
    CAST(IMP_Bruto AS DECIMAL(10,4)) AS IMP_Obtenido
INTO #TempImprocedencia_SupV2
FROM (
    VALUES 
        ('Ops_Member_1228',    0.2687),
        ('Ops_Member_1287',         0.0807),
        ('Ops_Member_1247',     0.3282),
        ('Ops_Member_1215',    0.3087),
        ('Ops_Member_1254',      0.2487),
        ('Ops_Member_1194',  0.3149),
        ('Ops_Member_1272',       0.2837),
        ('Ops_Member_1183',  0.0922),
        ('Ops_Member_1214',   0.0883),
        ('Ops_Member_1177', 0.1422),
        ('Ops_Member_1263',      0.1230),
        ('Ops_Member_1277',       0.1355),
        ('Ops_Member_1253',      0.1171),
        ('Ops_Member_1283',        0.1246),
        ('Ops_Member_1219',    0.1432),
        ('Ops_Member_1258',      0.1328),
        ('Ops_Member_1265',      0.1326),
        ('Ops_Member_1243',     0.1093),
        ('Ops_Member_1266',      0.1916),
        ('Ops_Member_1284',        0.1965),
        ('Ops_Member_1220',    0.2702),
        ('Ops_Member_1190',  0.1184),
        ('Ops_Member_1140',0.3201),
        ('Ops_Member_1242',     0.3437),
        ('Ops_Member_1213',   0.3131),
        ('Ops_Member_1212',   0.3256),
        ('Ops_Member_1204',   0.3772),
        ('Ops_Member_1261',      0.1598),
        ('Ops_Member_1223',    0.1764),
        ('Ops_Member_1244',     0.1525)
) AS T(Supervisor, IMP_Bruto);

-- =========================================================================================
-- 9. CONSOLIDADO EN MEMORIA Y DESPIVOTADO FINAL
-- =========================================================================================
;WITH CTE_Mapeo_Base_Agentes AS (
    SELECT 
        ll.Id_Ccms,
        ll.CoordinadorLimpio,
        ISNULL(ll.Atendidas, 0) AS Llamadas_Contestadas,
        ISNULL(ll.AHT_IN, 0) AS AHT_Obtenido,
        ISNULL(nps.NPS_Pct, 0) AS NPS_Obtenido,
        CASE WHEN ISNULL(ll.Atendidas, 0) = 0 THEN 0 ELSE ISNULL(tr.TotalTransferias, 0) * 1.0 / ll.Atendidas END AS TX_Obtenido
    FROM #TempLlamadas_SupV2 ll
    LEFT JOIN #TempTransferencias_SupV2 tr ON ll.Id_Ccms = tr.Id_Ccms
    LEFT JOIN #TempNPS_SupV2 nps ON ll.Id_Ccms = nps.Id_Ccms
),

CTE_Agrupacion_Supervisores AS (
    SELECT 
        C.Supervisor AS CoordinadorLimpio,
        SUM(ISNULL(A.Llamadas_Contestadas, 0)) AS Llamadas_Sumadas,
        
        -- AHT Ponderado Oficial
        CAST(SUM(ISNULL(A.AHT_Obtenido, 0) * ISNULL(A.Llamadas_Contestadas, 0)) * 1.0 / NULLIF(SUM(ISNULL(A.Llamadas_Contestadas, 0)), 0) AS DECIMAL(18,6)) AS AHT_Promedio,
        
        -- Promedios operativos
        AVG(A.NPS_Obtenido) AS NPS_Promedio,
        AVG(A.TX_Obtenido) AS TX_Promedio,

        -- ABS Ácido
        CASE WHEN ISNULL(abs.ABS_ACIDO_Bruto, 0) > 1.00 THEN 1.00 ELSE ISNULL(abs.ABS_ACIDO_Bruto, 0) END AS ABS_Acido_Promedio,
        
        -- FCR General y por Colas Específicas del equipo del Supervisor
        F.FCR7D_VDF AS FCR_Promedio,
        F.FCR_COLA_GENERAL_VDF AS FCR_General_Promedio,
        F.FCR_COLA_Soho_VDF AS FCR_Soho_Promedio,
        F.FCR_COLA_EASY_VDF AS FCR_Easy_Promedio,
        F.FCR7D_COLA_FACTURA_VDF AS FCR_Factura_Promedio,
        F.FCR_COLA_Logistica_VDF AS FCR_Logistica_Promedio,

        -- Improcedencia a nivel Supervisor
        imp.IMP_Obtenido AS IMP_Promedio
        
    FROM #TempCoordinadores_SupV2 C
    LEFT JOIN CTE_Mapeo_Base_Agentes A ON C.Supervisor = A.CoordinadorLimpio
    LEFT JOIN #TempFCR_SupV2 F ON C.Supervisor = F.CoordinadorLimpio
    LEFT JOIN #TempABS_Acido_SupV2 abs ON C.IdCCMS_Coord = abs.IdCCMS_Coord
    LEFT JOIN #TempImprocedencia_SupV2 imp ON C.Supervisor = imp.Supervisor
    GROUP BY 
        C.Supervisor,
        abs.ABS_ACIDO_Bruto,
        F.FCR7D_VDF,
        F.FCR_COLA_GENERAL_VDF,
        F.FCR_COLA_Soho_VDF,
        F.FCR_COLA_EASY_VDF,
        F.FCR7D_COLA_FACTURA_VDF,
        F.FCR_COLA_Logistica_VDF,
        imp.IMP_Obtenido
)

SELECT 
    @BeginPeriod AS BeginPeriod,
    @EndPeriod AS EndPeriod,
    'NovaCore BPO' AS Country,
    'OffShore' AS Market,
    'Kestrel Telecom' AS Client,
    'MASS UNIT_A' AS LobName,
    'Ops_Member_979' AS SubLobName,
    CAST(C.IdCCMS_Coord AS BIGINT) AS CcmsID,
    KpiName,
    Score
FROM CTE_Agrupacion_Supervisores S
INNER JOIN #TempCoordinadores_SupV2 C ON S.CoordinadorLimpio = C.Supervisor
CROSS APPLY (
    VALUES 
        -- KPIs FCR calculados por cola específica según la gestión de su equipo
        ('FCR__COLA_GENERAL_VDF',          CAST(FCR_General_Promedio AS DECIMAL(18,4))),
        ('FCR_COLA_Soho_VDF',              CAST(FCR_Soho_Promedio AS DECIMAL(18,4))),
        ('FCR__COLA_EASY_VDF',             CAST(FCR_Easy_Promedio AS DECIMAL(18,4))),
        ('FCR7D_COLA FACTURA_VDF',         CAST(FCR_Factura_Promedio AS DECIMAL(18,4))),
        ('FCR__COLA_Logistica_VDF',        CAST(FCR_Logistica_Promedio AS DECIMAL(18,4))),
        ('FCR7D_VDF',                      CAST(FCR_Promedio AS DECIMAL(18,4))),
        
        -- Demás KPIs
        ('NPS_VDF',                        CAST(NPS_Promedio AS DECIMAL(18,4))),
        ('% ABS _Acido_VDF',               CAST(ABS_Acido_Promedio AS DECIMAL(18,4))),
        ('AHT_VDF',                        CAST(AHT_Promedio AS DECIMAL(18,4))),
        ('% Consecucion_General_VDF',      CAST(0.8680 AS DECIMAL(18,4))),
        
        -- KPI IMPROCEDENCIA AGREGADO
        ('IMPROCEDENCIA DEL FO AL BO_VDF', CAST(IMP_Promedio AS DECIMAL(18,4)))
) AS Unpivoted(KpiName, Score)
WHERE Score IS NOT NULL
ORDER BY C.IdCCMS_Coord, KpiName;