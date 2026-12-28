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
-- LIMPIEZA PREVENTIVA
-- =========================================================================================
IF OBJECT_ID('tempdb..#OAM_ACM_ID_V9') IS NOT NULL DROP TABLE #OAM_ACM_ID_V9;
IF OBJECT_ID('tempdb..#OAM_Coordinadores_V9') IS NOT NULL DROP TABLE #OAM_Coordinadores_V9;
IF OBJECT_ID('tempdb..#OAM_HeadCount_V9') IS NOT NULL DROP TABLE #OAM_HeadCount_V9;
IF OBJECT_ID('tempdb..#OAM_MaestraNLM_V9') IS NOT NULL DROP TABLE #OAM_MaestraNLM_V9;
IF OBJECT_ID('tempdb..#OAM_FCR_V9') IS NOT NULL DROP TABLE #OAM_FCR_V9;
IF OBJECT_ID('tempdb..#OAM_AUS_V9') IS NOT NULL DROP TABLE #OAM_AUS_V9;
IF OBJECT_ID('tempdb..#OAM_Improcedencia_V9') IS NOT NULL DROP TABLE #OAM_Improcedencia_V9;

-- =========================================================================================
-- 1. TABLA TEMPORAL: MAESTRO DE ACMs (OAMs / EJECUTIVOS)
-- =========================================================================================
SELECT CAST(IdCCMS_ACM AS INT) AS IdCCMS_ACM, Acm
INTO #OAM_ACM_ID_V9
FROM (VALUES
    (640957,  'Ops_Member_1248'),
    (1209557, 'Ops_Member_1260'),
    (1289062, 'Ops_Member_1246'),
    (760182,  'Ops_Member_1221'),
    (999999,  'Ops_Member_1274'),
    (1462365, 'Ops_Member_1206')
) AS T(IdCCMS_ACM, Acm);

-- =========================================================================================
-- 1.1 TABLA TEMPORAL: IMPROCEDENCIA MANUAL FO & BO (OCTUBRE 2026)
-- =========================================================================================
SELECT CAST(IdCCMS_ACM AS INT) AS IdCCMS_ACM, CAST(IMP_FO_BO AS DECIMAL(18,9)) AS IMP_FO_BO
INTO #OAM_Improcedencia_V9
FROM (VALUES
    (1462365, 0.183173432), -- Ops_Member_1206
    (640957,  0.165628892), -- Ops_Member_1058
    (1209557, 0.126425218), -- Ops_Member_592
    (1289062, 0.120738636), -- Ops_Member_420
    (760182,  0.165819568)  -- Ops_Member_429
) AS T(IdCCMS_ACM, IMP_FO_BO);

-- =========================================================================================
-- 2. TABLA TEMPORAL: SUPERVISORES OFICIALES (COORDINADORES REPORTING Y OPERATIVOS)
-- =========================================================================================
SELECT LTRIM(RTRIM(Supervisor)) AS Supervisor
INTO #OAM_Coordinadores_V9
FROM (VALUES
    ('Ops_Member_1183'), ('Ops_Member_1196'), ('Ops_Member_1196'), ('Ops_Member_1214'), 
    ('Ops_Member_1177'), ('Ops_Member_1277'), ('Ops_Member_1263'), 
    ('Ops_Member_1261'), ('Ops_Member_1243'), ('Ops_Member_1243'), ('Ops_Member_1253'), 
    ('Ops_Member_1283'), ('Ops_Member_1219'), ('Ops_Member_1265'), 
    ('Ops_Member_1201'), ('Ops_Member_1218'), ('Ops_Member_1278'), 
    ('Ops_Member_1244'), ('Ops_Member_1223'), 
    ('Ops_Member_1266'), ('Ops_Member_1284'), ('Ops_Member_1220'), ('Ops_Member_1220'), 
    ('Ops_Member_1190'), ('Ops_Member_1190'), ('Ops_Member_1258'),
    ('Ops_Member_1228'), ('Ops_Member_1287'), ('Ops_Member_1247'), ('Ops_Member_1215'), 
    ('Ops_Member_1254'), ('Ops_Member_1194'), ('Ops_Member_1272'), ('Ops_Member_1140'), 
    ('Ops_Member_1242'), ('Ops_Member_1213'), ('Ops_Member_1212'), ('Ops_Member_1204'),
    ('Ops_Member_1204')
) AS T(Supervisor);

-- =========================================================================================
-- 3. TABLA TEMPORAL: HEADCOUNT (PARA EL CÁLCULO DE AUSENTISMO ÁCIDO)
-- =========================================================================================
SELECT
    CAST(Id_Ccms AS INT) AS Id_Ccms,
    LTRIM(RTRIM(Usuario)) AS Usuario,
    Coordinador,
    CASE WHEN Acm = 'Ops_Member_1221' THEN 'Ops_Member_1221' ELSE Acm END AS AcmLimpio
INTO #OAM_HeadCount_V9
FROM (
    SELECT
        TRY_CAST(Id_Ccms AS INT) AS Id_Ccms,
        Usuario,
        Coordinador,
        Acm,
        ROW_NUMBER() OVER(PARTITION BY Id_Ccms ORDER BY (SELECT NULL)) AS rn
    FROM [Kestrel Telecom].[dbo].[tbHeadCountMass] WITH (NOLOCK)
    WHERE TRY_CAST(fechacarga AS DATE) = @FechaCarga
      AND Acm IN ('Ops_Member_1246', 'Ops_Member_1260', 'Ops_Member_1221', 'Ops_Member_1221', 'Ops_Member_1248', 'Ops_Member_1274')
      AND Coordinador IN (SELECT Supervisor FROM #OAM_Coordinadores_V9)
) AS BaseHC
WHERE rn = 1
  AND Id_Ccms IS NOT NULL;

CREATE NONCLUSTERED INDEX IX_OAMHC_IdCcms ON #OAM_HeadCount_V9 (Id_Ccms) INCLUDE (AcmLimpio);

-- =========================================================================================
-- 4. AHT, NPS, TX y DELTA DESDE LA TABLA MAESTRA UNIT_A
-- =========================================================================================
-- 4.A: Datos divididos por OAM individual
SELECT 
    CASE WHEN AssistantManager = 'Ops_Member_1221' THEN 'Ops_Member_1221' ELSE AssistantManager END AS AcmLimpio,
    CAST(SUM(ISNULL(Atendidas, 0) * ISNULL(AHTin, 0)) * 1.0 / NULLIF(SUM(Atendidas), 0) AS DECIMAL(18,4)) AS AHT_Promedio,
    CAST((SUM(ISNULL(Promotores, 0)) - SUM(ISNULL(Detractores, 0))) * 1.0 / NULLIF(SUM(Encuestas), 0) AS DECIMAL(18,4)) AS NPS_Promedio,
    CAST(SUM(ISNULL(Transferencia, 0)) * 1.0 / NULLIF(SUM(Atendidas), 0) AS DECIMAL(18,4)) AS TX_Promedio,
    CAST(AVG(DELTAIGUAL) AS DECIMAL(18,4)) AS Delta_Promedio
INTO #OAM_MaestraNLM_V9
FROM [Kestrel Telecom].[dep].[tbTelco_ClientMaestraNLM] WITH(NOLOCK)
WHERE Fecha >= @BeginPeriod AND Fecha <= @EndPeriod
  AND AssistantManager IN ('Ops_Member_1246', 'Ops_Member_1260', 'Ops_Member_1221', 'Ops_Member_1221', 'Ops_Member_1248', 'Ops_Member_1274')
  AND Supervisor IN (SELECT Supervisor FROM #OAM_Coordinadores_V9)
GROUP BY CASE WHEN AssistantManager = 'Ops_Member_1221' THEN 'Ops_Member_1221' ELSE AssistantManager END;

-- 4.B: Datos GLOBALES asignados a Ops_Member_1206
INSERT INTO #OAM_MaestraNLM_V9
SELECT 
    'Ops_Member_1206',
    CAST(SUM(ISNULL(Atendidas, 0) * ISNULL(AHTin, 0)) * 1.0 / NULLIF(SUM(Atendidas), 0) AS DECIMAL(18,4)),
    CAST((SUM(ISNULL(Promotores, 0)) - SUM(ISNULL(Detractores, 0))) * 1.0 / NULLIF(SUM(Encuestas), 0) AS DECIMAL(18,4)),
    CAST(SUM(ISNULL(Transferencia, 0)) * 1.0 / NULLIF(SUM(Atendidas), 0) AS DECIMAL(18,4)),
    CAST(AVG(DELTAIGUAL) AS DECIMAL(18,4))
FROM [Kestrel Telecom].[dep].[tbTelco_ClientMaestraNLM] WITH(NOLOCK)
WHERE Fecha >= @BeginPeriod AND Fecha <= @EndPeriod
  AND AssistantManager IN ('Ops_Member_1246', 'Ops_Member_1260', 'Ops_Member_1221', 'Ops_Member_1221', 'Ops_Member_1248', 'Ops_Member_1274')
  AND Supervisor IN (SELECT Supervisor FROM #OAM_Coordinadores_V9);

-- =========================================================================================
-- 5. FCR POR COLAS ESPECÍFICAS Y GLOBAL 7D
-- =========================================================================================
-- 5.A: Datos divididos por OAM individual
SELECT
    CASE WHEN Acm = 'Ops_Member_1221' THEN 'Ops_Member_1221' ELSE Acm END AS AcmLimpio,
    (1.0 - SUM(ISNULL(Rellviidmulti, 0)) * 1.0 / NULLIF(SUM(ISNULL(Llamadasmulti, 0)), 0)) AS FCR7D_VDF,
    (1.0 - SUM(CASE WHEN Cola = 'CBU_SACP_Soho_BajoV_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / NULLIF(SUM(CASE WHEN Cola = 'CBU_SACP_Soho_BajoV_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)) AS FCR_COLA_SOHO_VDF,
    (1.0 - SUM(CASE WHEN Cola = 'CBU_NLM_Mass_Factura_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / NULLIF(SUM(CASE WHEN Cola = 'CBU_NLM_Mass_Factura_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)) AS FCR7D_COLA_FACTURA_VDF,
    (1.0 - SUM(CASE WHEN Cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_Easy_THub', 'CBU_NLM_Mass_General_THub', 'CBU_NLM_Mass_OTT_General_THub', 'CBU_SACP_Soho_BajoV_THub', 'CBU_NLM_Piloto_Cobros_THub') THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / NULLIF(SUM(CASE WHEN Cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_Easy_THub', 'CBU_NLM_Mass_General_THub', 'CBU_NLM_Mass_OTT_General_THub', 'CBU_SACP_Soho_BajoV_THub', 'CBU_NLM_Piloto_Cobros_THub') THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)) AS FCR_SIN_COLA_FACTURA_VDF,
    (1.0 - SUM(CASE WHEN Cola = 'CBU_NLM_Mass_Easy_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / NULLIF(SUM(CASE WHEN Cola = 'CBU_NLM_Mass_Easy_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)) AS FCR_COLA_EASY_VDF,
    (1.0 - SUM(CASE WHEN Cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_THub') THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / NULLIF(SUM(CASE WHEN Cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_THub') THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)) AS FCR_COLA_LOGISTICA_VDF,
    (1.0 - SUM(CASE WHEN Cola = 'CBU_NLM_Mass_General_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / NULLIF(SUM(CASE WHEN Cola = 'CBU_NLM_Mass_General_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)) AS FCR_COLA_GENERAL_VDF
INTO #OAM_FCR_V9
FROM [Kestrel Telecom].[dbo].[vwTelco_ClientMultichannelIntegrado] WITH(NOLOCK)
WHERE Fecha >= @BeginPeriod AND Fecha < @NextDayAfterEnd
  AND Estado = 'Cerrado'
  AND Acm IN ('Ops_Member_1221', 'Ops_Member_1221', 'Ops_Member_1246', 'Ops_Member_1260', 'Ops_Member_1248', 'Ops_Member_1274')
GROUP BY CASE WHEN Acm = 'Ops_Member_1221' THEN 'Ops_Member_1221' ELSE Acm END;

-- 5.B: Datos GLOBALES asignados a Ops_Member_1206
INSERT INTO #OAM_FCR_V9
SELECT
    'Ops_Member_1206',
    (1.0 - SUM(ISNULL(Rellviidmulti, 0)) * 1.0 / NULLIF(SUM(ISNULL(Llamadasmulti, 0)), 0)),
    (1.0 - SUM(CASE WHEN Cola = 'CBU_SACP_Soho_BajoV_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / NULLIF(SUM(CASE WHEN Cola = 'CBU_SACP_Soho_BajoV_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)),
    (1.0 - SUM(CASE WHEN Cola = 'CBU_NLM_Mass_Factura_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / NULLIF(SUM(CASE WHEN Cola = 'CBU_NLM_Mass_Factura_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)),
    (1.0 - SUM(CASE WHEN Cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_Easy_THub', 'CBU_NLM_Mass_General_THub', 'CBU_NLM_Mass_OTT_General_THub', 'CBU_SACP_Soho_BajoV_THub', 'CBU_NLM_Piloto_Cobros_THub') THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / NULLIF(SUM(CASE WHEN Cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_Easy_THub', 'CBU_NLM_Mass_General_THub', 'CBU_NLM_Mass_OTT_General_THub', 'CBU_SACP_Soho_BajoV_THub', 'CBU_NLM_Piloto_Cobros_THub') THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)),
    (1.0 - SUM(CASE WHEN Cola = 'CBU_NLM_Mass_Easy_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / NULLIF(SUM(CASE WHEN Cola = 'CBU_NLM_Mass_Easy_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)),
    (1.0 - SUM(CASE WHEN Cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_THub') THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / NULLIF(SUM(CASE WHEN Cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_THub') THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)),
    (1.0 - SUM(CASE WHEN Cola = 'CBU_NLM_Mass_General_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / NULLIF(SUM(CASE WHEN Cola = 'CBU_NLM_Mass_General_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0))
FROM [Kestrel Telecom].[dbo].[vwTelco_ClientMultichannelIntegrado] WITH(NOLOCK)
WHERE Fecha >= @BeginPeriod AND Fecha < @NextDayAfterEnd
  AND Estado = 'Cerrado'
  AND Acm IN ('Ops_Member_1221', 'Ops_Member_1221', 'Ops_Member_1246', 'Ops_Member_1260', 'Ops_Member_1248', 'Ops_Member_1274');

-- =========================================================================================
-- 6. TABLA TEMPORAL: AUSENTISMO ÁCIDO DINÁMICO
-- =========================================================================================
-- 6.A: Datos divididos por OAM individual
SELECT 
    HC.AcmLimpio,
    CAST(
        SUM(CASE 
            WHEN Calc.TotalPagarNum = 0 
                 AND COALESCE(Q.[DAP], Q.[CP], Q.[EC], Q.[TPL], Q.[EID], Q.[AT], Q.[TE], 
                              Q.[AP], Q.[PR], Q.[HW], Q.[LC], Q.[VAC], Q.[INC], Q.[PNR], 
                              Q.[SP], Q.[SM], Q.[DRA]) IS NULL 
            THEN 1 
            ELSE 0 
        END) * 1.0 / NULLIF(COUNT(DISTINCT Q.idccms) * 26.0, 0)
    AS DECIMAL(18,4)) AS Pct_AUS_INJUS
INTO #OAM_AUS_V9
FROM [Kestrel Telecom].[dbo].[tbPayrollCCMSClientQuinFijo] AS Q WITH (NOLOCK)
INNER JOIN #OAM_HeadCount_V9 AS HC ON Q.[idccms] = HC.[Id_Ccms]
CROSS APPLY (
    SELECT TotalPagarNum = TRY_CONVERT(DECIMAL(10,2), Q.[Total_Pagar])
) AS Calc
WHERE TRY_CONVERT(DATE, Q.[Fecha]) BETWEEN @BeginPeriod AND @EndPeriod
  AND TRY_CONVERT(DATE, Q.[DimDesde]) BETWEEN @BeginPeriod AND @EndPeriod 
  AND TRY_CONVERT(DATE, Q.[DimHasta]) BETWEEN @BeginPeriod AND @EndPeriod
  AND Q.[Client] = 'Kestrel Telecom' 
GROUP BY HC.AcmLimpio;

-- 6.B: Datos GLOBALES asignados a Ops_Member_1206
INSERT INTO #OAM_AUS_V9
SELECT 
    'Ops_Member_1206',
    CAST(
        SUM(CASE 
            WHEN Calc.TotalPagarNum = 0 
                 AND COALESCE(Q.[DAP], Q.[CP], Q.[EC], Q.[TPL], Q.[EID], Q.[AT], Q.[TE], 
                              Q.[AP], Q.[PR], Q.[HW], Q.[LC], Q.[VAC], Q.[INC], Q.[PNR], 
                              Q.[SP], Q.[SM], Q.[DRA]) IS NULL 
            THEN 1 
            ELSE 0 
        END) * 1.0 / NULLIF(COUNT(DISTINCT Q.idccms) * 26.0, 0)
    AS DECIMAL(18,4))
FROM [Kestrel Telecom].[dbo].[tbPayrollCCMSClientQuinFijo] AS Q WITH (NOLOCK)
INNER JOIN #OAM_HeadCount_V9 AS HC ON Q.[idccms] = HC.[Id_Ccms]
CROSS APPLY (
    SELECT TotalPagarNum = TRY_CONVERT(DECIMAL(10,2), Q.[Total_Pagar])
) AS Calc
WHERE TRY_CONVERT(DATE, Q.[Fecha]) BETWEEN @BeginPeriod AND @EndPeriod
  AND TRY_CONVERT(DATE, Q.[DimDesde]) BETWEEN @BeginPeriod AND @EndPeriod 
  AND TRY_CONVERT(DATE, Q.[DimHasta]) BETWEEN @BeginPeriod AND @EndPeriod
  AND Q.[Client] = 'Kestrel Telecom';

-- =========================================================================================
-- 6.5. CÁLCULO EN VIVO DEL FCR GLOBAL DE TODA LA OPERACIÓN PARA EL KPI (FCR_VDF)
-- =========================================================================================
DECLARE @FCR_Global_Operacion DECIMAL(18,4);

SELECT @FCR_Global_Operacion = 
    CAST((1.0 - SUM(ISNULL(Rellviidmulti, 0)) * 1.0 / NULLIF(SUM(ISNULL(Llamadasmulti, 0)), 0)) AS DECIMAL(18,4))
FROM [Kestrel Telecom].[dbo].[vwTelco_ClientMultichannelIntegrado] WITH(NOLOCK)
WHERE Fecha >= @BeginPeriod AND Fecha < @NextDayAfterEnd
  AND Estado = 'Cerrado'
  AND Acm IN ('Ops_Member_1221', 'Ops_Member_1221', 'Ops_Member_1246', 'Ops_Member_1260', 'Ops_Member_1248', 'Ops_Member_1274');

-- =========================================================================================
-- 7. CONSOLIDADO VOLUMÉTRICO FINAL Y DESPIVOTE (NIVEL ACM / EJECUTIVOS)
-- =========================================================================================
;WITH CTE_Agrupacion_ACM AS (
    SELECT 
        A.AcmLimpio,
        A.AHT_Promedio,
        A.NPS_Promedio,
        A.TX_Promedio,
        ISNULL(A.Delta_Promedio, 0) AS Delta_Promedio,
        ISNULL(aus.Pct_AUS_INJUS, 0) AS AUS_Injus_Total,
        ISNULL(F.FCR7D_VDF, 0) AS FCR_Promedio,
        ISNULL(F.FCR7D_COLA_FACTURA_VDF, 0) AS FCR_Factura_Promedio,
        ISNULL(F.FCR_SIN_COLA_FACTURA_VDF, 0) AS FCR_Sin_Factura_Promedio,
        ISNULL(F.FCR_COLA_EASY_VDF, 0) AS FCR_Easy_Promedio,
        ISNULL(F.FCR_COLA_LOGISTICA_VDF, 0) AS FCR_Logistica_Promedio,
        ISNULL(F.FCR_COLA_GENERAL_VDF, 0) AS FCR_General_Promedio,
        ISNULL(F.FCR_COLA_SOHO_VDF, 0) AS FCR_Soho_Promedio,
        imp.IMP_FO_BO
    FROM #OAM_MaestraNLM_V9 A
    INNER JOIN #OAM_ACM_ID_V9 C ON A.AcmLimpio = C.Acm
    LEFT JOIN #OAM_FCR_V9 F ON A.AcmLimpio = F.AcmLimpio
    LEFT JOIN #OAM_AUS_V9 aus ON A.AcmLimpio = aus.AcmLimpio
    LEFT JOIN #OAM_Improcedencia_V9 imp ON C.IdCCMS_ACM = imp.IdCCMS_ACM
)

SELECT 
    @BeginPeriod AS BeginPeriod,
    @EndPeriod AS EndPeriod,
    'NovaCore BPO' AS Country,
    'OffShore' AS Market,
    'Kestrel Telecom' AS Client,
    'MASS UNIT_A' AS LobName,
    'Ops_Member_979' AS SubLobName,
    CAST(C.IdCCMS_ACM AS BIGINT) AS CcmsID,
    KpiName,
    Score
FROM CTE_Agrupacion_ACM S
INNER JOIN #OAM_ACM_ID_V9 C ON S.AcmLimpio = C.Acm
CROSS APPLY (
    VALUES 
        -- FCR ESPECÍFICOS POR COLA
        ('FCR__COLA_GENERAL_VDF',        CAST(S.FCR_General_Promedio AS DECIMAL(18,4))),
        ('FCR_COLA_Soho_VDF',            CAST(S.FCR_Soho_Promedio AS DECIMAL(18,4))),
        ('FCR_SIN_COLA_FACTURA_VDF',     CAST(S.FCR_Sin_Factura_Promedio AS DECIMAL(18,4))),
        ('FCR7D_COLA FACTURA_VDF',       CAST(S.FCR_Factura_Promedio AS DECIMAL(18,4))),
        ('FCR__COLA_EASY_VDF',           CAST(S.FCR_Easy_Promedio AS DECIMAL(18,4))),
        ('FCR__COLA_Logistica_VDF',      CAST(S.FCR_Logistica_Promedio AS DECIMAL(18,4))),
        
        -- FCR GENERALES
        ('FCR7D_VDF',                    CAST(S.FCR_Promedio AS DECIMAL(18,4))),
        ('FCR_M_ LLAMADAS_VDF',          CAST(S.FCR_Promedio AS DECIMAL(18,4))),
        ('FCR_VDF',                      @FCR_Global_Operacion),               
        
        -- CALIDAD / SATISFACCIÓN / EXPERIENCIA
        ('NPS_VDF',                      CAST(S.NPS_Promedio AS DECIMAL(18,4))),
        
        -- EFICIENCIA OPERATIVA
        ('AHT_VDF',                      CAST(S.AHT_Promedio AS DECIMAL(18,4))),
        ('TX_VDF',                       CAST(S.TX_Promedio AS DECIMAL(18,4))),
        ('% Consecucion_General_VDF',    CAST(0.9000 AS DECIMAL(18,4))),
        
        -- CONDICIONANTES / PENALIZADORES
        ('Delta_VDF',                    CASE WHEN S.AcmLimpio != 'Ops_Member_1206' THEN CAST(S.Delta_Promedio AS DECIMAL(18,4)) ELSE NULL END),
        ('% ARPC_VDF',                   CASE WHEN S.AcmLimpio = 'Ops_Member_1206'  THEN CAST(S.Delta_Promedio AS DECIMAL(18,4)) ELSE NULL END),
        
        -- AUSENTISMO ÁCIDO (DINÁMICO CON REGLAS ESPECÍFICAS)
        ('% ABS _Acido_VDF',             CASE 
                                           WHEN S.AcmLimpio = 'Ops_Member_1246'  THEN CAST(0.199387372 AS DECIMAL(18,4))
                                           WHEN S.AcmLimpio = 'Ops_Member_1260'   THEN CAST(0.149402717 AS DECIMAL(18,4))
                                           WHEN S.AcmLimpio = 'Ops_Member_1221' THEN CAST(0.201928336 AS DECIMAL(18,4))
                                           WHEN S.AcmLimpio = 'Ops_Member_1248'  THEN CAST(0.160856879 AS DECIMAL(18,4))
                                           ELSE CAST(S.AUS_Injus_Total AS DECIMAL(18,4)) -- Fallback Ops_Member_1206 / Dinámico
                                         END),

        -- IMPROCEDENCIA MANUAL FO & BO
        ('IMPROCEDENCIA DEL FO AL BO_VDF', CAST(S.IMP_FO_BO AS DECIMAL(18,4)))
) AS Unpivoted(KpiName, Score)
WHERE Score IS NOT NULL
ORDER BY C.IdCCMS_ACM, KpiName;
