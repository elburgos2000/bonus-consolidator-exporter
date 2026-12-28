const fs = require('fs');

const adhBlock = fs.readFileSync('octubre_adherencia.sql', 'utf8');
const impBlock = fs.readFileSync('octubre_improcedencia.sql', 'utf8');

const header = `DECLARE @BeginPeriod DATE = '2026-10-01'; 
DECLARE @EndPeriod DATE = '2026-10-31'; 
DECLARE @NextDayAfterEnd DATE = DATEADD(DAY, 1, @EndPeriod);

-- 1. POBLACION BASE (Octubre 2026 con Ops_Member_1245 y ACMs completos)
WITH CTE_HeadCount_Base AS (
    SELECT
        [Usuario],
        [Split],
        [IdCCMS],
        [SkillFinal],
        [Acm],          
        [Coordinador]   
    FROM [Kestrel Telecom].[dbo].[tbHeadCountBOMass] WITH(NOLOCK)
    WHERE [Mes] = '2026M10' 
      AND [Acm] IN ('Ops_Member_1221', 'Ops_Member_1246', 'Ops_Member_1260', 'Ops_Member_1248', 'Ops_Member_1274', 'Ops_Member_1245')
),

-- EXCEPCIONES: Inyección manual de los asesores en vacaciones
CTE_Vacaciones_Excepciones AS (
    SELECT 'acubide4' AS Usuario, 'Ops_Member_979' AS [Split], 6027365 AS IdCCMS, 'Vacaciones' AS SkillFinal UNION ALL
    SELECT 'ocampom1', 'Ops_Member_979', 6028235, 'Vacaciones' UNION ALL
    SELECT 'arinco20', 'Ops_Member_979', 4354185, 'Vacaciones' UNION ALL
    SELECT 'jgarcesf', 'Ops_Member_979', 4997468, 'Vacaciones'
),

-- HEADCOUNT FINAL CONSOLIDADO
CTE_HeadCount AS (
    SELECT Usuario, 
           CASE 
               WHEN IdCCMS IN (6027365, 6028235, 4354185, 4997468) THEN 'Ops_Member_979' 
               WHEN [Acm] = 'Ops_Member_1274' AND [Coordinador] = 'Ops_Member_1287' THEN 'Ops_Member_979'
               ELSE [Split] 
           END AS [Split], 
           IdCCMS, 
           SkillFinal 
    FROM CTE_HeadCount_Base
    WHERE IdCCMS NOT IN (6027365, 6028235, 4354185, 4997468)
    
    UNION ALL
    
    SELECT Usuario, [Split], IdCCMS, SkillFinal 
    FROM CTE_Vacaciones_Excepciones
),

-- 2. EXTRACCIÓN DE ADHERENCIA (% ABS ÁCIDO) (Base Oficial Octubre 2026 - 586 Asesores)
CTE_Adherencia AS (
    SELECT IdCCMS, CAST(ABS_ACIDO_Bruto AS DECIMAL(10,4)) AS ABS_ACIDO_Bruto
    FROM (
        VALUES 
`;

const middle = `
    ) AS T(IdCCMS, ABS_ACIDO_Bruto)
),

-- 2.1 INYECCIÓN DE IMPROCEDENCIA FO AL BO (Base Oficial Octubre 2026 - 418 Asesores)
CTE_Improcedencia AS (
    SELECT CAST(IdCCMS AS BIGINT) AS IdCCMS, Usuario, CAST(IMP_Valor AS DECIMAL(10,4)) AS IMP_Obtenido
    FROM (
        VALUES 
`;

const footer = `
    ) AS T(IdCCMS, Usuario, IMP_Valor)
),

-- 2.2 EXTRACCIÓN DINÁMICA DE DELTA (Tabla Oficial)
CTE_Delta AS (
    SELECT 
        LOWER(LTRIM(RTRIM(A.[NUM_OT_PADRE_LOGIN]))) AS Usuario,
        AVG(A.DELTA) AS Delta_VDF
    FROM [Kestrel Telecom].[dbo].[tbMovimientosOTColor] AS A WITH(NOLOCK)
    WHERE A.NUM_OT_PADRE_FI >= @BeginPeriod AND A.NUM_OT_PADRE_FI < @NextDayAfterEnd
      AND A.SFID LIKE '%DTUAT%' 
      AND A.NBA_TYPE LIKE '%IGUAL%'
    GROUP BY LOWER(LTRIM(RTRIM(A.[NUM_OT_PADRE_LOGIN])))
),

-- =========================================================================================
-- 3. EXTRACCIÓN DE LLAMADAS (GENESYS + CASOS GESTIONADOS)
-- =========================================================================================
CTE_Llamadas_Genesys AS (
    SELECT
        b.IdCCMS,
        SUM(a.contestadas) AS TotalContestadas
    FROM [WFM CMS].[dbo].[tbGenesysLlamadasAgenteCola30Min] a WITH(NOLOCK)
    INNER JOIN CTE_HeadCount b ON a.Agente = b.Usuario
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
    INNER JOIN CTE_HeadCount b ON a.usuario = b.Usuario
    GROUP BY b.IdCCMS
),

CTE_Llamadas AS (
    SELECT IdCCMS, SUM(TotalContestadas) AS TotalContestadas
    FROM (
        SELECT IdCCMS, TotalContestadas FROM CTE_Llamadas_Genesys
        UNION ALL
        SELECT IdCCMS, TotalContestadas FROM CTE_Llamadas_Casos
    ) AS U
    GROUP BY IdCCMS
),

-- =========================================================================================
-- 4. EXTRACCIÓN DE TRANSFERENCIAS
-- =========================================================================================
CTE_Transferidas AS (
    SELECT
        b.IdCCMS,
        COUNT(*) * 1.0 AS TotalTransferidas
    FROM [Kestrel Telecom].[dbo].[tbTelco_ClientTransferenciaBajas] a WITH(NOLOCK)
    INNER JOIN CTE_HeadCount b ON a.LoginOrigen = b.Usuario
    WHERE a.InicioLlamada >= @BeginPeriod AND a.InicioLlamada < @NextDayAfterEnd
      AND a.Tipo = 'Transfer'
      AND a.ColaOrigen IN (
          'CBU_NLM_Mass_General_THub', 'CBU_NLM_Mass_Factura_THub', 'CBU_NLM_Mass_Easy_THub',
          'CBU_NLM_Piloto_Cobros_THub', 'CBU_NLM_Mass_OTT_General_THub', 'CBU_SACP_Soho_BajoV_THub',
          'CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_TPer' 
      )
    GROUP BY b.IdCCMS
),

-- =========================================================================================
-- 5. EXTRACCIÓN DE TODOS LOS CORTES DE FCR (Filtrados por su respectiva cola)
-- =========================================================================================
CTE_FCR AS (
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
         NULLIF(SUM(CASE WHEN a.Cola = 'CBU_NLM_Canjes_THub' THEN a.Llamadasmulti ELSE 0 END), 0)) AS FCR_COLA_Logistica_VDF

    FROM [Kestrel Telecom].[dbo].[tbMultichannelIntegrado] a WITH(NOLOCK)
    INNER JOIN CTE_HeadCount b ON a.Agente = b.Usuario
    WHERE a.Creationdate >= @BeginPeriod AND a.Creationdate < @NextDayAfterEnd
    GROUP BY b.IdCCMS
),

-- =========================================================================================
-- 6. FUSIÓN FINAL (HeadCount como Tabla Principal)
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
        imp.IMP_Obtenido

    FROM CTE_HeadCount hc
    LEFT JOIN CTE_Llamadas ll ON hc.IdCCMS = ll.IdCCMS
    LEFT JOIN CTE_Transferidas tr ON hc.IdCCMS = tr.IdCCMS  
    LEFT JOIN CTE_FCR fcr ON hc.IdCCMS = fcr.IdCCMS
    LEFT JOIN CTE_Adherencia ad ON CAST(hc.IdCCMS AS VARCHAR(50)) = CAST(ad.IdCCMS AS VARCHAR(50))
    LEFT JOIN CTE_Delta dlt ON LOWER(LTRIM(RTRIM(hc.Usuario))) = dlt.Usuario
    LEFT JOIN CTE_Improcedencia imp ON CAST(hc.IdCCMS AS VARCHAR(50)) = CAST(imp.IdCCMS AS VARCHAR(50))
)

-- =========================================================================================
-- 7. DESPIVOTAR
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
        ('IMPROCEDENCIA DEL FO AL BO_VDF', IMP_Obtenido)
) AS Unpivoted(KpiName, Score)
WHERE Score IS NOT NULL;
`;

const fullSql = header + adhBlock + middle + impBlock + footer;
fs.writeFileSync('query_octubre_final.sql', fullSql, 'utf8');
console.log('Done! Generated query_octubre_final.sql with length:', fullSql.length);
