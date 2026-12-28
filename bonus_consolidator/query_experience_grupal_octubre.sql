USE Kestrel Telecom;
SET NOCOUNT ON;
SET DATEFORMAT ymd;

-- ============================================================================
-- PASO 0: DECLARACION DE VARIABLES Y FILTROS MAESTROS
-- ============================================================================
DECLARE @FechaInicio DATE = '2026-10-01';
DECLARE @FechaFin DATE = '2026-10-31';
DECLARE @FechaCarga DATE = '2026-10-01';

DECLARE @MisAcm TABLE (NombreAcm VARCHAR(100));
INSERT INTO @MisAcm VALUES 
 ('Ops_Member_1246')
,('Ops_Member_1260')
,('Ops_Member_1221')
,('Ops_Member_1221')
,('Ops_Member_1248')
,('Ops_Member_1274')
,('Ops_Member_1245');

-- ============================================================================
-- PASO 1: TABLA TEMPORAL DE ASESORES (CE) - EL DESTINO DE LOS DATOS (DEDUPLICADO)
-- ============================================================================
IF OBJECT_ID('tempdb..#TempAsesoresCE') IS NOT NULL 
    DROP TABLE #TempAsesoresCE;

;WITH Asesores_Raw AS (
    SELECT 
        CASE 
            WHEN Id_Ccms = '5989116' THEN 'Ops_Member_1253'
            WHEN Id_Ccms = '2819386' OR Usuario = 'jpulidoo' THEN 'Ops_Member_1190'
            ELSE Coordinador 
        END AS Coordinador,
        Agente,
        Usuario AS Citrix,
        CAST(Id_Ccms AS INT) AS IdCCMS,
        
        REPLACE(REPLACE(TRANSLATE(LTRIM(RTRIM(
            CASE 
                WHEN Id_Ccms = '5989116' THEN 'Ops_Member_1253'
                WHEN Id_Ccms = '2819386' OR Usuario = 'jpulidoo' THEN 'Ops_Member_1190'
                WHEN LEN(LTRIM(RTRIM([Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '')) = 3 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 4) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM([Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '')) = 2 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 3) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM([Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '')) = 1 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 2) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 1)
                ELSE LTRIM(RTRIM([Coordinador]))
            END
        )), 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', ''), '´', '') + '1' AS LlaveUnicaCoordinador,
        ROW_NUMBER() OVER (
            PARTITION BY Id_Ccms 
            ORDER BY TRY_CAST(fechacarga AS DATE) DESC
        ) AS RN_Asesor
    FROM [Kestrel Telecom].[dbo].[tbHeadCountMass] WITH (NOLOCK)
    WHERE (
        Id_Ccms IN (
            -- Neo Front
            '3271025', '6199460', '5782582', '5325615', '5177528', '4983773', '5622874', '5223146', '4804043', '2819386',
            -- Neo Easy
            '5998471', '5942781',
            -- Neo Factura
            '5665290', '5782570', '5665003', '6043375', '5989116',
            -- Neo Soho
            '6040264', '5176491', '4955264'
        ) 
        OR Usuario IN (
            'mcadenaf', 'mpined20', 'smonte11', 'smarcha4', 'jcalde86', 'aberna44', 
            'cguerr53', 'slopez27', 'sbohorq6', 'caspril1', 'lvelas22', 'cvelasqq', 
            'jcacer22', 'mmosquev', 'kgonza67', 'efierro3', 'walvare3', 'dmontanf',
            'jpulidoo'
        )
    )
    AND TRY_CAST(fechacarga AS DATE) = @FechaCarga
)
SELECT 
    Coordinador,
    Agente,
    Citrix,
    IdCCMS,
    LlaveUnicaCoordinador
INTO #TempAsesoresCE
FROM Asesores_Raw
WHERE RN_Asesor = 1;

-- ============================================================================
-- PASO 2: TABLA TEMPORAL DE SUPERVISORES - EL ANCLA PARA EL MODELO
-- ============================================================================
IF OBJECT_ID('tempdb..#TempCoordinadores') IS NOT NULL 
    DROP TABLE #TempCoordinadores;

SELECT DISTINCT
    REPLACE(REPLACE(TRANSLATE(LTRIM(RTRIM(
       CASE 
          WHEN LEN(LTRIM(RTRIM([Agente]))) - LEN(REPLACE(LTRIM(RTRIM([Agente])), ' ', '')) = 3 
              THEN PARSENAME(REPLACE(LTRIM(RTRIM([Agente])), ' ', '.'), 4) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Agente])), ' ', '.'), 2)
          WHEN LEN(LTRIM(RTRIM([Agente]))) - LEN(REPLACE(LTRIM(RTRIM([Agente])), ' ', '')) = 2 
              THEN PARSENAME(REPLACE(LTRIM(RTRIM([Agente])), ' ', '.'), 3) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Agente])), ' ', '.'), 2)
          WHEN LEN(LTRIM(RTRIM([Agente]))) - LEN(REPLACE(LTRIM(RTRIM([Agente])), ' ', '')) = 1 
              THEN PARSENAME(REPLACE(LTRIM(RTRIM([Agente])), ' ', '.'), 2) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Agente])), ' ', '.'), 1)
          ELSE LTRIM(RTRIM([Agente]))
       END
       )), 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', ''), '´', '') + '1' AS LlaveUnicaSupervisor,
       
      'Ops_Member_979' AS MODELO
      
INTO #TempCoordinadores
FROM [Kestrel Telecom].[dbo].[tbHeadCountMass] WITH (NOLOCK)
WHERE [Id_Ccms] IN (
    '6006832','3349497','622158','4331113','1859670','1990839',
    '4951800','3186943','5223146','2363021','1405684',
    '5352555','5223150','5173665','3186012','974229',
    '5039704','4512000','2318268','3025689','814532',
    '5276398','2819386','1970486','3271025','5666855',
    '5177528','4955264','4997505','4297055',
    '5732793','5989041','6040264','5176491','5665290',
    '5966295','5782570','5861712','5665003','6043375',
    '5998471','5942781','4804043','6199460','5782582',
    '5225229','5325615','1753151','5622874','4983773','5989116'
)
AND [Split] NOT IN ('Formador')
AND TRY_CAST(fechacarga AS DATE) = @FechaCarga;

-- ============================================================================
-- PASO 3: CALCULOS DE KPIS POR COORDINADOR (CTEs)
-- ============================================================================
;WITH CTE_Skill AS (
    SELECT
        skill,
        DetalleSkill,
        Lob,
        SubLob,
        ROW_NUMBER() OVER (PARTITION BY DetalleSkill ORDER BY skill DESC) AS RN
    FROM [WFM CMS].[dbo].tblobskillproductivos WITH(NOLOCK)
    WHERE Hasta IS NULL
),

CTE_Headcount AS (
    SELECT
         Usuario
        ,Coordinador
        ,Acm
        ,Split
        ,ROW_NUMBER() OVER (
            PARTITION BY Usuario
            ORDER BY TRY_CAST(FechaCarga AS DATE) DESC
        ) AS RN_HC
    FROM [Kestrel Telecom].[dbo].[tbHeadCountMass] WITH(NOLOCK)
    WHERE Usuario <> 'kminabo'
      AND TRY_CAST(fechacarga AS DATE) = @FechaCarga
),

DatosLimpiosFCR AS (
    SELECT 
        REPLACE(REPLACE(TRANSLATE(LTRIM(RTRIM(
            CASE 
                WHEN LEN(LTRIM(RTRIM([Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '')) = 3 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 4) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM([Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '')) = 2 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 3) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM([Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '')) = 1 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 2) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 1)
                ELSE LTRIM(RTRIM([Coordinador]))
            END
        )), 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', ''), '´', '') + '1' AS LlaveUnicaCoordinador,
        Llamadasmulti,
        Rellviidmulti
    FROM [Kestrel Telecom].dbo.vwTelco_ClientMultichannelIntegrado WITH (NOLOCK)
    WHERE cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_Easy_THub', 'CBU_NLM_Mass_Factura_THub', 'CBU_NLM_Mass_General_THub', 'CBU_NLM_Mass_OTT_General_THub', 'CBU_SACP_Soho_BajoV_THub')
       AND TRY_CAST(Fecha AS DATE) BETWEEN @FechaInicio AND @FechaFin 
       AND Acm IN (SELECT NombreAcm FROM @MisAcm)
       AND Estado = 'Cerrado'
),

FCR_Agrupado AS (
    SELECT 
         LlaveUnicaCoordinador
        ,1 - (SUM(ISNULL(Rellviidmulti, 0)) * 1.0 / NULLIF(SUM(ISNULL(Llamadasmulti, 0)), 0)) AS FCR
    FROM DatosLimpiosFCR
    GROUP BY LlaveUnicaCoordinador
),

FCR_Globales AS (
    SELECT 
        1 - (SUM(ISNULL(Rellviidmulti, 0)) * 1.0 / NULLIF(SUM(ISNULL(Llamadasmulti, 0)), 0)) AS FCR_OPS_General,
        1 - (SUM(CASE WHEN cola = 'CBU_NLM_Mass_Factura_THub' THEN ISNULL(Rellviidmulti, 0) ELSE 0 END) * 1.0 / 
             NULLIF(SUM(CASE WHEN cola = 'CBU_NLM_Mass_Factura_THub' THEN ISNULL(Llamadasmulti, 0) ELSE 0 END), 0)) AS FCR_OPS_Factura
    FROM [Kestrel Telecom].dbo.vwTelco_ClientMultichannelIntegrado WITH (NOLOCK)
    WHERE cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_Easy_THub', 'CBU_NLM_Mass_Factura_THub', 'CBU_NLM_Mass_General_THub', 'CBU_NLM_Mass_OTT_General_THub', 'CBU_SACP_Soho_BajoV_THub')
      AND TRY_CAST(Fecha AS DATE) BETWEEN @FechaInicio AND @FechaFin 
      AND Acm IN (SELECT NombreAcm FROM @MisAcm)
),

BaseLlamadas AS (
    SELECT 
        REPLACE(REPLACE(TRANSLATE(LTRIM(RTRIM(
            CASE 
                WHEN LEN(LTRIM(RTRIM(hc.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '')) = 3 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 4) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM(hc.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '')) = 2 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 3) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM(hc.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '')) = 1 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 2) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 1)
                ELSE LTRIM(RTRIM(hc.[Coordinador]))
            END
        )), 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', ''), '´', '') + '1' AS LlaveUnicaCoordinador,
        g.Contestadas
    FROM [WFM CMS].[dbo].[tbGenesysLlamadasAgenteCola30Min] AS g WITH (NOLOCK)
    LEFT JOIN CTE_Skill AS s
        ON g.Cola = s.DetalleSkill AND s.RN = 1
    INNER JOIN CTE_Headcount AS hc
        ON g.Agente = hc.Usuario AND hc.RN_HC = 1
    WHERE TRY_CAST(g.Fecha AS DATE) BETWEEN @FechaInicio AND @FechaFin
      AND s.Lob IN ('UNIT_A','General','PREPAGO','UNIT_A 2','MASS UNIT_A','Canal Ingles','Cobros')
      AND REPLACE(g.Cola, 'VQ_', '') IS NOT NULL 
      AND REPLACE(g.Cola, 'VQ_', '') <> ''
      AND hc.Acm IN (SELECT NombreAcm FROM @MisAcm)
),

Llamadas_Agrupadas AS (
    SELECT 
        LlaveUnicaCoordinador,
        SUM(ISNULL(Contestadas, 0)) AS Total_Contestadas
    FROM BaseLlamadas
    GROUP BY LlaveUnicaCoordinador
),

BaseTransferencias AS (
    SELECT 
        REPLACE(REPLACE(TRANSLATE(LTRIM(RTRIM(
            CASE 
                WHEN LEN(LTRIM(RTRIM(hc.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '')) = 3 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 4) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM(hc.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '')) = 2 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 3) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM(hc.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '')) = 1 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 2) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 1)
                ELSE LTRIM(RTRIM(hc.[Coordinador]))
            END
        )), 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', ''), '´', '') + '1' AS LlaveUnicaCoordinador
    FROM [Kestrel Telecom].[dbo].[tbTelco_ClientTransferenciaBajas] AS t WITH (NOLOCK)
    LEFT JOIN CTE_Skill AS b
        ON LTRIM(RTRIM(t.ColaOrigen)) = REPLACE(LTRIM(RTRIM(b.DetalleSkill)), 'VQ_', '') AND b.RN = 1
    INNER JOIN CTE_Headcount AS hc
        ON t.LoginOrigen = hc.Usuario AND hc.RN_HC = 1
    WHERE TRY_CAST(t.InicioLlamada AS DATE) >= @FechaInicio
      AND TRY_CAST(t.InicioInteracc AS DATE) BETWEEN @FechaInicio AND @FechaFin
      AND b.Lob IN ('UNIT_A', 'General', 'UNIT_A 2', 'MASS UNIT_A')
      AND t.Tipo = 'Transfer'
      AND t.ColaOrigen IS NOT NULL 
      AND t.ColaOrigen <> ''
      AND hc.Acm IN (SELECT NombreAcm FROM @MisAcm)
),

Transferencias_Agrupadas AS (
    SELECT 
        LlaveUnicaCoordinador,
        COUNT(*) AS Total_Transferidas
    FROM BaseTransferencias
    GROUP BY LlaveUnicaCoordinador
),

BaseOT_Delta AS (
    SELECT 
        REPLACE(REPLACE(TRANSLATE(LTRIM(RTRIM(
            CASE 
                WHEN LEN(LTRIM(RTRIM([Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '')) = 3 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 4) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM([Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '')) = 2 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 3) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM([Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '')) = 1 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 2) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 1)
                ELSE LTRIM(RTRIM([Coordinador]))
            END
        )), 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', ''), '´', '') + '1' AS LlaveUnicaCoordinador,
        DELTA
    FROM Kestrel Telecom.dbo.tbMovimientosOTColor WITH (NOLOCK)
    WHERE TRY_CAST(NUM_OT_PADRE_FI AS DATE) BETWEEN @FechaInicio AND @FechaFin 
      AND Sfid LIKE '%DTUAT70%' 
      AND NBA_TYPE LIKE '%Igual%' 
      AND TIPO_RECO IN ('RECO OK', 'No Reco')
      AND Coordinador IS NOT NULL
),

OTDelta_Agrupadas AS (
    SELECT 
        LlaveUnicaCoordinador,
        AVG(ISNULL(DELTA, 0)) AS Total_Delta
    FROM BaseOT_Delta
    GROUP BY LlaveUnicaCoordinador
),

BaseOTVolumen AS (
    SELECT 
        REPLACE(REPLACE(TRANSLATE(LTRIM(RTRIM(
            CASE 
                WHEN LEN(LTRIM(RTRIM([Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '')) = 3 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 4) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM([Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '')) = 2 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 3) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM([Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '')) = 1 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 2) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM([Coordinador])), ' ', '.'), 1)
                ELSE LTRIM(RTRIM([Coordinador]))
            END
        )), 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', ''), '´', '') + '1' AS LlaveUnicaCoordinador,
        CASE 
            WHEN [COLOR_CALIDUS] IN ('AZUL', 'VERDE', 'AMARILLO') THEN 1 
            ELSE 0 
        END AS Es_OT_Valida
    FROM [Kestrel Telecom].[dbo].[tbMovimientosOTColor] WITH (NOLOCK)
    WHERE CANAL = 'DTUAT' 
      AND SFID LIKE '%DTUAT70%' 
      AND ANIO = CAST(YEAR(@FechaInicio) AS VARCHAR) 
      AND MES = CAST(MONTH(@FechaInicio) AS VARCHAR)
      AND Coordinador IS NOT NULL
      AND NBA_TYPE LIKE '%Igual%'
),

OTVolumen_Agrupadas AS (
    SELECT 
        LlaveUnicaCoordinador,
        SUM(Es_OT_Valida) AS Total_OTs_Volumen
    FROM BaseOTVolumen
    GROUP BY LlaveUnicaCoordinador
),

BaseCanjes AS (
    SELECT 
        REPLACE(REPLACE(TRANSLATE(LTRIM(RTRIM(
            CASE 
                WHEN LEN(LTRIM(RTRIM(h.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(h.[Coordinador])), ' ', '')) = 3 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(h.[Coordinador])), ' ', '.'), 4) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(h.[Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM(h.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(h.[Coordinador])), ' ', '')) = 2 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(h.[Coordinador])), ' ', '.'), 3) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(h.[Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM(h.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(h.[Coordinador])), ' ', '')) = 1 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(h.[Coordinador])), ' ', '.'), 2) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(h.[Coordinador])), ' ', '.'), 1)
                ELSE LTRIM(RTRIM(h.[Coordinador]))
            END
        )), 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', ''), '´', '') + '1' AS LlaveUnicaCoordinador,
        CASE 
            WHEN a.tipo = 'canjes pos' THEN 1 
            ELSE 0 
        END AS Es_Canje
    FROM Kestrel Telecom.dbo.tbmassnetas AS a WITH (NOLOCK)
    LEFT JOIN CTE_Headcount AS h
        ON a.[Login] = h.Usuario AND h.RN_HC = 1
    WHERE a.canal = 'DTUAT'
      AND TRY_CAST(a.FECHA_INS AS DATE) BETWEEN @FechaInicio AND @FechaFin
      AND h.Acm IN (SELECT NombreAcm FROM @MisAcm)
      AND h.Coordinador IS NOT NULL
),

Canjes_Agrupados AS (
    SELECT 
        LlaveUnicaCoordinador,
        SUM(Es_Canje) AS Total_Canjes
    FROM BaseCanjes
    GROUP BY LlaveUnicaCoordinador
),

-- ============================================================================
-- PASO 3.5: CALCULO Y AGRUPACION DE NPS (PROMEDIO SIMPLE POR AGENTE)
-- ============================================================================
BaseNPS_Deduplicado AS (
    SELECT 
        n.login AS UsuarioAgente,
        n.VF_NUMERO
    FROM (
        SELECT *,
               ROW_NUMBER() OVER (
                   PARTITION BY ([login] + CONVERT(VARCHAR(8), [fecha], 112)) 
                   ORDER BY [Timestamp] DESC
               ) AS Fila_Duplicada
        FROM [Kestrel Telecom].[dbo].[tbTelco_ClientNPS] WITH (NOLOCK)
        WHERE TRY_CAST([fecha] AS DATE) BETWEEN @FechaInicio AND @FechaFin
    ) n
    WHERE n.Fila_Duplicada = 1
),

NPS_Por_Agente AS (
    SELECT 
        n.UsuarioAgente,
        REPLACE(REPLACE(TRANSLATE(LTRIM(RTRIM(
            CASE 
                WHEN LEN(LTRIM(RTRIM(hc.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '')) = 3 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 4) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM(hc.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '')) = 2 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 3) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM(hc.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '')) = 1 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 2) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 1)
                ELSE LTRIM(RTRIM(hc.[Coordinador]))
            END
        )), 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', ''), '´', '') + '1' AS LlaveUnicaCoordinador,
        
        CAST((SUM(CASE WHEN n.VF_NUMERO >= 9 THEN 1 ELSE 0 END) - 
             (SUM(CASE WHEN n.VF_NUMERO BETWEEN 0 AND 3 THEN 1 ELSE 0 END) + SUM(CASE WHEN n.VF_NUMERO BETWEEN 4 AND 6 THEN 1 ELSE 0 END))) * 1.0 / 
             NULLIF(COUNT(n.VF_NUMERO), 0) AS DECIMAL(18,4)) AS NPS_Pct
             
    FROM BaseNPS_Deduplicado n
    INNER JOIN CTE_Headcount hc
        ON n.UsuarioAgente = hc.Usuario AND hc.RN_HC = 1
    WHERE hc.Acm IN (SELECT NombreAcm FROM @MisAcm)
    GROUP BY 
        n.UsuarioAgente,
        REPLACE(REPLACE(TRANSLATE(LTRIM(RTRIM(
            CASE 
                WHEN LEN(LTRIM(RTRIM(hc.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '')) = 3 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 4) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM(hc.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '')) = 2 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 3) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 2)
                WHEN LEN(LTRIM(RTRIM(hc.[Coordinador]))) - LEN(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '')) = 1 
                    THEN PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 2) + ' ' + PARSENAME(REPLACE(LTRIM(RTRIM(hc.[Coordinador])), ' ', '.'), 1)
                ELSE LTRIM(RTRIM(hc.[Coordinador]))
            END
        )), 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', ''), '´', '') + '1'
),

NPS_Agrupado AS (
    SELECT 
        LlaveUnicaCoordinador,
        AVG(NPS_Pct) AS Total_NPS
    FROM NPS_Por_Agente
    GROUP BY LlaveUnicaCoordinador
),

-- ============================================================================
-- PASO 3.6: AUSENTISMO ACIDO (DEDUPLICADO POR LLAVE UNICA)
-- ============================================================================
Ausentismo_Agrupado AS (
    SELECT 
        REPLACE(TRANSLATE(Supervisor, 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', '') + '1' AS LlaveUnicaCoordinador,
        MAX(CAST(CASE WHEN ABS_ACIDO_Bruto > 1.00 THEN 1.00 ELSE ABS_ACIDO_Bruto END AS DECIMAL(10,5))) AS ABS_ACIDO
    FROM (
        VALUES 
            ('Ops_Member_1228',    0.2623),
            ('Ops_Member_1245',     1.0000),
            ('Nicolle Garavito',  0.1226),
            ('Ops_Member_1235',    0.2085),
            ('Ops_Member_1183',  0.1624),
            ('Ops_Member_1214',   0.1932),
            ('Ops_Member_1177', 0.1367), -- Ajustado a 13.67%
            ('Ops_Member_1277',       0.1765),
            ('Ops_Member_1263',      0.1662),
            ('Ops_Member_1243',     0.1736),
            ('Ops_Member_1253',      0.1285),
            ('Ops_Member_1283',        0.2214),
            ('Ops_Member_1219',    0.1109),
            ('Ops_Member_1265',      0.1324),
            ('Ops_Member_1258',      0.1607),
            ('Ops_Member_1261',      0.2170),
            ('Ops_Member_1244',     0.1924),
            ('Ops_Member_1223',    0.1819),
            ('Ops_Member_1266',      0.1658),
            ('Ops_Member_1284',        0.1904),
            ('Ops_Member_1220',    0.1737),
            ('Ops_Member_1190',  0.1522),
            ('Marisol Lopez',     0.1119),
            ('Leidy Barreto',     0.1477),
            ('Mayra Castro',      0.2079),
            ('Karen Mora',        0.1325),
            ('Andrea Castaneda',  0.1485),
            ('Carlos Gonzalez',   0.1299),
            ('Wendy Alarcon',     0.1528),
            ('Ops_Member_1287',         0.1800),
            ('Sergio Alvarez',    0.1750),
            ('Luis Parra',        0.1600),
            ('Brayan Pineda',     0.1500)
    ) AS A(Supervisor, ABS_ACIDO_Bruto)
    GROUP BY REPLACE(TRANSLATE(Supervisor, 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', '') + '1'
),

-- ============================================================================
-- PASO 3.7: IMPROCEDENCIA FO AL BO (DEDUPLICADO POR LLAVE UNICA)
-- ============================================================================
Improcedencia_Agrupada AS (
    SELECT 
        REPLACE(TRANSLATE(Supervisor, 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', '') + '1' AS LlaveUnicaCoordinador,
        MAX(CAST(IMP_Bruto AS DECIMAL(10,4))) AS IMP_Obtenido
    FROM (
        VALUES 
            ('Ops_Member_1283',        0.1246),
            ('Ops_Member_1223',    0.1764),
            ('Ops_Member_1244',     0.1525),
            ('Ops_Member_1177', 0.1422),
            ('Ops_Member_1253',      0.1171),
            ('Ops_Member_1258',      0.1328),
            ('Ops_Member_1261',      0.1598),
            ('Ops_Member_1190',  0.1184),
            ('Ops_Member_1220',    0.2702),
            ('Ops_Member_1284',        0.1965),
            ('Ops_Member_1183',  0.0922),
            ('Ops_Member_1214',   0.0883),
            ('Ops_Member_1287',         0.0807),
            ('Ops_Member_1263',      0.1230),
            ('Ops_Member_1277',       0.1355)
    ) AS I(Supervisor, IMP_Bruto)
    GROUP BY REPLACE(TRANSLATE(Supervisor, 'áéíóúÁÉÍÓÚñÑüÜ', 'aeiouAEIOUnNuU'), ' ', '') + '1'
),

-- ============================================================================
-- PASO 4: CRUCE DE METRICAS A NIVEL ASESOR
-- ============================================================================
Cruce_Base AS (
    SELECT 
        ISNULL(T.MODELO, 'Ops_Member_979') AS Modelo,
        A.IdCCMS,
        A.Citrix,
        A.Agente,
        A.Coordinador AS Supervisor,
        
        ISNULL(L.Total_Contestadas, 0) AS Contestadas,
        ISNULL(TR.Total_Transferidas, 0) AS Transferidas,
        
        CAST(ISNULL(TR.Total_Transferidas, 0) * 1.0 / NULLIF(L.Total_Contestadas, 0) AS DECIMAL(10,4)) AS P_TX,
        
        CAST(ISNULL(F.FCR, 0) AS DECIMAL(10,4)) AS FCR,
        
        CAST(
            CASE 
                WHEN A.Coordinador LIKE '%Jenny%' OR A.Coordinador LIKE '%Bueno%' THEN G.FCR_OPS_Factura 
                ELSE G.FCR_OPS_General 
            END AS DECIMAL(10,4)
        ) AS FCR_OPS,
        
        CAST(ISNULL(O.Total_Delta, 0) AS DECIMAL(10,2)) AS Delta,
        ISNULL(OV.Total_OTs_Volumen, 0) AS Volumen_OTs,
        ISNULL(C.Total_Canjes, 0) AS Canjes,
        CAST(ISNULL(N.Total_NPS, 0) AS DECIMAL(10,4)) AS NPS,
        ISNULL(AB.ABS_ACIDO, 0.00000) AS ABS_ACIDO,
        ISNULL(IMP.IMP_Obtenido, 0.0000) AS Improcedencia

    FROM #TempAsesoresCE A
    LEFT JOIN #TempCoordinadores T 
        ON A.LlaveUnicaCoordinador = T.LlaveUnicaSupervisor
    LEFT JOIN Llamadas_Agrupadas L 
        ON A.LlaveUnicaCoordinador = L.LlaveUnicaCoordinador
    LEFT JOIN Transferencias_Agrupadas TR 
        ON A.LlaveUnicaCoordinador = TR.LlaveUnicaCoordinador
    LEFT JOIN FCR_Agrupado F 
        ON A.LlaveUnicaCoordinador = F.LlaveUnicaCoordinador
    LEFT JOIN OTDelta_Agrupadas O 
        ON A.LlaveUnicaCoordinador = O.LlaveUnicaCoordinador
    LEFT JOIN OTVolumen_Agrupadas OV
        ON A.LlaveUnicaCoordinador = OV.LlaveUnicaCoordinador
    LEFT JOIN Canjes_Agrupados C
        ON A.LlaveUnicaCoordinador = C.LlaveUnicaCoordinador
    LEFT JOIN NPS_Agrupado N
        ON A.LlaveUnicaCoordinador = N.LlaveUnicaCoordinador
    LEFT JOIN Ausentismo_Agrupado AB
        ON A.LlaveUnicaCoordinador = AB.LlaveUnicaCoordinador
    LEFT JOIN Improcedencia_Agrupada IMP
        ON A.LlaveUnicaCoordinador = IMP.LlaveUnicaCoordinador
    CROSS JOIN FCR_Globales G 
),

-- ============================================================================
-- PASO 5: CALCULADORA DE BONOS Y MATEMATICA DE PAGOS (OCTUBRE EXP GRUPAL)
-- ============================================================================
Bonos_Base AS (
    SELECT *,
        -- BONO FCR
        CASE 
            -- Grupo 1 (Front / Soho / Factura): Piso 3 = 800k, Piso 2 = 600k, Piso 1 = 400k
            WHEN Supervisor LIKE '%Conde%' OR Supervisor LIKE '%Angie%' OR Supervisor LIKE '%Tulia%' OR Supervisor LIKE '%Alexa%' THEN
                CASE WHEN FCR >= 0.680 THEN 800000 WHEN FCR >= 0.670 THEN 600000 WHEN FCR >= 0.660 THEN 400000 ELSE 0 END
            WHEN Supervisor LIKE '%Jonnathan%' OR Supervisor LIKE '%Jhonatan%' THEN
                CASE WHEN FCR >= 0.700 THEN 800000 WHEN FCR >= 0.695 THEN 600000 WHEN FCR >= 0.685 THEN 400000 ELSE 0 END
            WHEN Supervisor LIKE '%Jenny%' THEN
                CASE WHEN FCR >= 0.795 THEN 800000 WHEN FCR >= 0.785 THEN 600000 WHEN FCR >= 0.775 THEN 400000 ELSE 0 END
            WHEN Supervisor LIKE '%Bueno%' THEN
                CASE WHEN FCR >= 0.810 THEN 800000 WHEN FCR >= 0.800 THEN 600000 WHEN FCR >= 0.790 THEN 400000 ELSE 0 END

            -- Grupo 2 (Easy / Retención / Lucely): Piso 3 = 800k, Piso 2 = 700k, Piso 1 = 600k
            WHEN Supervisor LIKE '%Lucely%' THEN
                CASE WHEN FCR >= 0.580 THEN 800000 WHEN FCR >= 0.570 THEN 700000 WHEN FCR >= 0.560 THEN 600000 ELSE 0 END
            WHEN Supervisor LIKE '%Karol%' OR Supervisor LIKE '%July%' THEN
                CASE WHEN FCR >= 0.595 THEN 800000 WHEN FCR >= 0.585 THEN 700000 WHEN FCR >= 0.575 THEN 600000 ELSE 0 END

            ELSE 0 
        END AS Bono_FCR,

        -- BONO OTs IGUAL A IGUAL (Piso 1 = 150.000, Piso 2 = 135.000)
        CASE 
            WHEN Supervisor LIKE '%Conde%' THEN
                CASE WHEN Volumen_OTs >= 156 THEN 150000 WHEN Volumen_OTs >= 140 THEN 135000 ELSE 0 END
            WHEN Supervisor LIKE '%Angie%' OR Supervisor LIKE '%Tulia%' THEN
                CASE WHEN Volumen_OTs >= 128 THEN 150000 WHEN Volumen_OTs >= 115 THEN 135000 ELSE 0 END
            WHEN Supervisor LIKE '%Alexa%' THEN
                CASE WHEN Volumen_OTs >= 136 THEN 150000 WHEN Volumen_OTs >= 122 THEN 135000 ELSE 0 END
            WHEN Supervisor LIKE '%Jonnathan%' OR Supervisor LIKE '%Jhonatan%' THEN
                CASE WHEN Volumen_OTs >= 124 THEN 150000 WHEN Volumen_OTs >= 112 THEN 135000 ELSE 0 END
            WHEN Supervisor LIKE '%Jenny%' THEN
                CASE WHEN Volumen_OTs >= 96 THEN 150000 WHEN Volumen_OTs >= 86 THEN 135000 ELSE 0 END
            WHEN Supervisor LIKE '%Bueno%' THEN
                CASE WHEN Volumen_OTs >= 100 THEN 150000 WHEN Volumen_OTs >= 90 THEN 135000 ELSE 0 END
            ELSE 0 -- Lucely, Karol y July no tienen bono OTs
        END AS Bono_OTs,

        -- BONO CANJES (Piso 1 = 200.000, Piso 2 = 180.000)
        CASE 
            WHEN Supervisor LIKE '%Conde%' THEN
                CASE WHEN Canjes >= 156 THEN 200000 WHEN Canjes >= 140 THEN 180000 ELSE 0 END
            WHEN Supervisor LIKE '%Angie%' OR Supervisor LIKE '%Tulia%' THEN
                CASE WHEN Canjes >= 128 THEN 200000 WHEN Canjes >= 115 THEN 180000 ELSE 0 END
            WHEN Supervisor LIKE '%Alexa%' THEN
                CASE WHEN Canjes >= 136 THEN 200000 WHEN Canjes >= 122 THEN 180000 ELSE 0 END
            WHEN Supervisor LIKE '%Jonnathan%' OR Supervisor LIKE '%Jhonatan%' THEN
                CASE WHEN Canjes >= 124 THEN 200000 WHEN Canjes >= 112 THEN 180000 ELSE 0 END
            WHEN Supervisor LIKE '%Jenny%' THEN
                CASE WHEN Canjes >= 96 THEN 200000 WHEN Canjes >= 86 THEN 180000 ELSE 0 END
            WHEN Supervisor LIKE '%Bueno%' THEN
                CASE WHEN Canjes >= 100 THEN 200000 WHEN Canjes >= 90 THEN 180000 ELSE 0 END
            ELSE 0 -- Lucely, Karol y July no tienen bono Canjes
        END AS Bono_Canjes
    FROM Cruce_Base
),

Prebono_Calculo AS (
    SELECT *,
        (Bono_FCR + Bono_OTs + Bono_Canjes) AS Prebono,

        -- Condicion 1: Transfer >= 5.5% Penaliza 10%
        CASE 
            WHEN P_TX >= 0.055 THEN 0.10 
            ELSE 0.0 
        END AS Pct_Penaliza_Tx,
        
        -- Condicion 2: Delta <= 2.00 Penaliza 10%
        CASE 
            WHEN Delta <= 2.00 THEN 0.10 
            ELSE 0.0 
        END AS Pct_Penaliza_Igual,

        -- Condicion 3: Ausentismo Acido >= 14% Penaliza 20%
        CASE 
            WHEN ABS_ACIDO >= 0.140 THEN 0.20 
            ELSE 0.0 
        END AS Pct_Penaliza_Abs,
        
        -- Condicion 4: Improcedencia <= 10% Acelera 10%
        CASE 
            WHEN Improcedencia > 0 AND Improcedencia <= 0.100 THEN 0.10
            ELSE 0.0 
        END AS Pct_Acelera
    FROM Bonos_Base
),

Desglose_Final AS (
    SELECT *,
        CAST(Prebono * Pct_Penaliza_Tx AS INT) AS Penalizador_Tx,
        CAST(Prebono * Pct_Penaliza_Igual AS INT) AS Penalizador_Igual,
        CAST(Prebono * Pct_Penaliza_Abs AS INT) AS Penalizador_Abs,
        CAST(Prebono * Pct_Acelera AS INT) AS Acelerador
    FROM Prebono_Calculo
)

-- ============================================================================
-- ORDEN DE LAS CUENTAS FINAL PARA EL EXCEL (DEDUPLICADO GARANTIZADO)
-- ============================================================================
SELECT 
    Modelo, IdCCMS, Citrix, Agente, Supervisor,
    Contestadas, Transferidas, P_TX, FCR, FCR_OPS, Delta, Volumen_OTs, Canjes, NPS, ABS_ACIDO, Improcedencia,
    
    Bono_FCR, 
    Bono_OTs, 
    Bono_Canjes, 
    Prebono,
    
    Penalizador_Tx, 
    Penalizador_Igual, 
    Penalizador_Abs,
    Acelerador,
    
    (Prebono - (Penalizador_Tx + Penalizador_Igual + Penalizador_Abs)) AS Prebono_Descuento,
    ((Prebono - (Penalizador_Tx + Penalizador_Igual + Penalizador_Abs)) + Acelerador) AS Total_Bonos

FROM Desglose_Final
ORDER BY Supervisor, Agente;
