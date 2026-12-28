USE Kestrel Telecom;
SET NOCOUNT ON;
SET DATEFORMAT ymd;

-- =========================================================================================
-- PARAMETROS DE FECHA (OCTUBRE 2026 - ACM Ops_Member_1197 / MASS UNIT_A 2)
-- =========================================================================================
DECLARE @BeginPeriod DATE = '2026-10-01'; 
DECLARE @EndPeriod DATE = '2026-10-31'; 
DECLARE @FechaCarga DATE = '2026-10-01';
DECLARE @NextDayAfterEnd DATE = DATEADD(DAY, 1, @EndPeriod);

-- =========================================================================================
-- LIMPIEZA PREVENTIVA DE TABLAS TEMPORALES EN TEMPDB
-- =========================================================================================
IF OBJECT_ID('tempdb..#TempHeadCount_Harold') IS NOT NULL DROP TABLE #TempHeadCount_Harold;
IF OBJECT_ID('tempdb..#TempLlamadas_Harold') IS NOT NULL DROP TABLE #TempLlamadas_Harold;
IF OBJECT_ID('tempdb..#TempTransferidas_Harold') IS NOT NULL DROP TABLE #TempTransferidas_Harold;
IF OBJECT_ID('tempdb..#TempFCR_Harold') IS NOT NULL DROP TABLE #TempFCR_Harold;
IF OBJECT_ID('tempdb..#TempDetraccion_Harold') IS NOT NULL DROP TABLE #TempDetraccion_Harold;
IF OBJECT_ID('tempdb..#TempAuxiliares_Harold') IS NOT NULL DROP TABLE #TempAuxiliares_Harold;
IF OBJECT_ID('tempdb..#TempConsolidado_Harold') IS NOT NULL DROP TABLE #TempConsolidado_Harold;

-- =========================================================================================
-- 1. TABLA TEMPORAL: POBLACION BASE DE AGENTES DE Ops_Member_1197 (UNIT_A 2)
-- Blindaje activo para nherre14 y deduplicación por usuario
-- =========================================================================================
SELECT 
    Usuario,
    IdCCMS,
    Coordinador,
    Acm
INTO #TempHeadCount_Harold
FROM (
    SELECT
        CASE 
            WHEN LOWER(LTRIM(RTRIM([Usuario]))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
            ELSE LOWER(LTRIM(RTRIM([Usuario]))) 
        END AS Usuario,
        CAST([Id_Ccms] AS BIGINT) AS IdCCMS,
        Coordinador,
        Acm,
        ROW_NUMBER() OVER(
            PARTITION BY CASE WHEN LOWER(LTRIM(RTRIM([Usuario]))) IN ('nherre12', 'nherre13') THEN 'nherre14' ELSE LOWER(LTRIM(RTRIM([Usuario]))) END 
            ORDER BY (SELECT NULL)
        ) AS rn
    FROM [Kestrel Telecom].[dbo].[tbHeadCountMass] WITH(NOLOCK)
    WHERE TRY_CAST([FechaCarga] AS DATE) = @FechaCarga
      AND ([Acm] = 'Ops_Member_1197' 
           OR [Coordinador] IN (
               'Ops_Member_1247', 'Ops_Member_1215', 'Ops_Member_1205', 
               'Ops_Member_1254', 'Ops_Member_1194', 'Ops_Member_1272'
           ))
      AND [Usuario] IS NOT NULL
      AND [Id_Ccms] IS NOT NULL
) AS BaseHC
WHERE rn = 1;

CREATE CLUSTERED INDEX CIX_HCHarold ON #TempHeadCount_Harold(Usuario);

-- =========================================================================================
-- 2. EXTRACCION DE LLAMADAS Y AHT (Consolidado General UNIT_A 2)
-- =========================================================================================
SELECT
    SUM(a.contestadas) AS TotalContestadas,
    SUM(a.AHT * a.contestadas) AS TotalHablando 
INTO #TempLlamadas_Harold
FROM [WFM CMS].[dbo].[tbGenesysLlamadasAgenteCola30Min] a WITH(NOLOCK)
INNER JOIN #TempHeadCount_Harold b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(a.Agente))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(a.Agente))) 
    END
) = b.Usuario
WHERE a.Fecha >= @BeginPeriod AND a.Fecha < @NextDayAfterEnd
  AND REPLACE(a.Cola, 'VQ_', '') IN ('CBU_NLM_Mass_General_2_THub');

-- =========================================================================================
-- 3. EXTRACCION DE TRANSFERENCIAS (Consolidado General UNIT_A 2)
-- =========================================================================================
SELECT
    COUNT(*) * 1.0 AS TotalTransferidas
INTO #TempTransferidas_Harold
FROM [Kestrel Telecom].[dbo].[tbTelco_ClientTransferenciaBajas] a WITH(NOLOCK)
INNER JOIN #TempHeadCount_Harold b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(a.LoginOrigen))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(a.LoginOrigen))) 
    END
) = b.Usuario
WHERE a.InicioLlamada >= @BeginPeriod AND a.InicioLlamada < @NextDayAfterEnd
  AND a.ColaOrigen IN ('CBU_NLM_Mass_General_2_THub');

-- =========================================================================================
-- 4. EXTRACCION DE FCR (Consolidado General UNIT_A 2)
-- =========================================================================================
SELECT
    CAST((1.0 - SUM(CASE WHEN a.Cola IN ('CBU_NLM_Mass_General_2_THub') THEN a.Rellviidmulti ELSE 0 END) * 1.0 / 
         NULLIF(SUM(CASE WHEN a.Cola IN ('CBU_NLM_Mass_General_2_THub') THEN a.Llamadasmulti ELSE 0 END), 0)) AS DECIMAL(18,4)) AS FCR7D_VDF
INTO #TempFCR_Harold
FROM [Kestrel Telecom].[dbo].[tbMultichannelIntegrado] a WITH(NOLOCK)
INNER JOIN #TempHeadCount_Harold b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(a.Agente))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(a.Agente))) 
    END
) = b.Usuario
WHERE a.Creationdate >= @BeginPeriod AND a.Creationdate < @NextDayAfterEnd;

-- =========================================================================================
-- 5. EXTRACCION DE DETRACCION NPS (% DETRACCION_VDF: Calificaciones 0 a 6)
-- Deduplicado por agente y día, tomando el último registro
-- =========================================================================================
SELECT 
    CAST(SUM(CASE WHEN n.VF_NUMERO BETWEEN 0 AND 6 THEN 1.0 ELSE 0.0 END) * 1.0
         / NULLIF(COUNT(n.login), 0) AS DECIMAL(18,4)) AS Detraccion_Pct
INTO #TempDetraccion_Harold
FROM (
    SELECT [login], [VF_NUMERO],
           ROW_NUMBER() OVER (
               PARTITION BY ([login] + CONVERT(VARCHAR(8), [fecha], 112)) 
               ORDER BY [Timestamp] DESC
           ) AS Fila_Duplicada
    FROM [Kestrel Telecom].[dbo].[tbTelco_ClientNPS] WITH (NOLOCK)
    WHERE TRY_CAST([fecha] AS DATE) >= @BeginPeriod AND TRY_CAST([fecha] AS DATE) < @NextDayAfterEnd
) n
INNER JOIN #TempHeadCount_Harold b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(n.login))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(n.login))) 
    END
) = b.Usuario
WHERE n.Fila_Duplicada = 1;

-- =========================================================================================
-- 6. EXTRACCION DE % AUXILIARES (Tiempos de logado y pausas)
-- =========================================================================================
SELECT 
    CAST(SUM(TRY_CONVERT(FLOAT, a.[AUX con codigo]) + TRY_CONVERT(FLOAT, ISNULL(a.[AUX por defecto], 0))) * 1.0 
         / NULLIF(SUM(TRY_CONVERT(FLOAT, a.[Tiempos de logado])), 0) AS DECIMAL(18,4)) AS Auxiliares_Pct
INTO #TempAuxiliares_Harold
FROM [WFM CMS].[dbo].[tbGenesysLlamadasyTiemposAgente30Min] a WITH(NOLOCK)
INNER JOIN #TempHeadCount_Harold b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(a.Agente))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(a.Agente))) 
    END
) = b.Usuario
WHERE a.Fecha >= @BeginPeriod AND a.Fecha < @NextDayAfterEnd;

-- =========================================================================================
-- 7. CONSOLIDADO FINAL PARA Ops_Member_1197 (CCMS 659333)
-- =========================================================================================
SELECT 
    659333 AS CcmsID,
    'Ops_Member_1197' AS NombreACM,
    ISNULL(ll.TotalContestadas, 0) AS Llamadas_Contestadas,
    CAST((ll.TotalHablando * 1.0 / NULLIF(ll.TotalContestadas, 0)) AS DECIMAL(18,4)) AS AHT_Obtenido,
    ISNULL(fcr.FCR7D_VDF, 0) AS FCR7D_Obtenido,
    CASE 
        WHEN ISNULL(ll.TotalContestadas, 0) = 0 THEN 0 
        ELSE CAST(ISNULL(tr.TotalTransferidas, 0) * 1.0 / ll.TotalContestadas AS DECIMAL(18,4)) 
    END AS TX_Obtenido,
    ISNULL(det.Detraccion_Pct, 0) AS Detraccion_Obtenida,
    ISNULL(aux.Auxiliares_Pct, 0) AS Auxiliares_Obtenido
INTO #TempConsolidado_Harold
FROM #TempLlamadas_Harold ll
CROSS JOIN #TempTransferidas_Harold tr
CROSS JOIN #TempFCR_Harold fcr
CROSS JOIN #TempDetraccion_Harold det
CROSS JOIN #TempAuxiliares_Harold aux;

-- =========================================================================================
-- 8. DESPIVOTE FINAL SEGUN MATRIZ UNIT_A 2 (MODELO SUP CUSTOMER EXPERT SERVICIO ATENCION)
-- =========================================================================================
SELECT 
    @BeginPeriod AS BeginPeriod,
    @EndPeriod AS EndPeriod,
    'NovaCore BPO' AS Country,
    'OffShore' AS Market,
    'Kestrel Telecom' AS Client,
    'MASS_NLM_2' AS LobName,
    'MASS_NLM_2' AS SubLobName,
    'MODELO SUP CUSTOMER EXPERT SERVICIO ATENCION' AS Modelo,
    C.CcmsID,
    Unpivoted.KpiName,
    Unpivoted.Score
FROM #TempConsolidado_Harold C
CROSS APPLY (
    VALUES 
        ('Llamadas Contestadas_VDF', CAST(C.Llamadas_Contestadas AS DECIMAL(18,4))),
        ('AHT_VDF',                 CAST(C.AHT_Obtenido AS DECIMAL(18,4))),
        ('FCR7D_VDF',               CAST(C.FCR7D_Obtenido AS DECIMAL(18,4))),
        ('% DETRACCION_VDF',        CAST(C.Detraccion_Obtenida AS DECIMAL(18,4))),
        ('TX_VDF',                  CAST(C.TX_Obtenido AS DECIMAL(18,4))),
        ('% AUXILIARES_VDF',        CAST(C.Auxiliares_Obtenido AS DECIMAL(18,4)))
) AS Unpivoted(KpiName, Score)
WHERE Unpivoted.Score IS NOT NULL;
