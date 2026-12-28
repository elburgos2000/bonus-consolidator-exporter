USE Kestrel Telecom;
SET NOCOUNT ON;
SET DATEFORMAT ymd;

-- =========================================================================================
-- PARAMETROS DE FECHA (OCTUBRE 2026 - UNIT_A 2 / SFID DTUAT703)
-- =========================================================================================
DECLARE @BeginPeriod DATE = '2026-10-01'; 
DECLARE @EndPeriod DATE = '2026-10-31'; 
DECLARE @FechaCarga DATE = '2026-10-01';
DECLARE @NextDayAfterEnd DATE = DATEADD(DAY, 1, @EndPeriod);

-- =========================================================================================
-- LIMPIEZA PREVENTIVA DE TABLAS TEMPORALES
-- =========================================================================================
IF OBJECT_ID('tempdb..#TempHeadCount') IS NOT NULL DROP TABLE #TempHeadCount;
IF OBJECT_ID('tempdb..#TempADH_Manual') IS NOT NULL DROP TABLE #TempADH_Manual;
IF OBJECT_ID('tempdb..#TempLlamadas') IS NOT NULL DROP TABLE #TempLlamadas;
IF OBJECT_ID('tempdb..#TempTransferidas') IS NOT NULL DROP TABLE #TempTransferidas;
IF OBJECT_ID('tempdb..#TempFCR') IS NOT NULL DROP TABLE #TempFCR;
IF OBJECT_ID('tempdb..#TempMalasPraxis') IS NOT NULL DROP TABLE #TempMalasPraxis;
IF OBJECT_ID('tempdb..#TempMovimientosOT') IS NOT NULL DROP TABLE #TempMovimientosOT;
IF OBJECT_ID('tempdb..#TempVentasBlindajes') IS NOT NULL DROP TABLE #TempVentasBlindajes;
IF OBJECT_ID('tempdb..#TempVentasNetas') IS NOT NULL DROP TABLE #TempVentasNetas;
IF OBJECT_ID('tempdb..#TempMapeoBase') IS NOT NULL DROP TABLE #TempMapeoBase;

-- =========================================================================================
-- 1. TABLA TEMPORAL: HEADCOUNT OFICIAL UNIT_A 2 (Ops_Member_1197 Y Ops_Member_1225)
-- Blindaje activo: nherre12 / nherre13 se unifican como nherre14
-- =========================================================================================
SELECT 
    CASE 
        WHEN LOWER(LTRIM(RTRIM([Usuario]))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM([Usuario]))) 
    END AS [Usuario],
    'NLM_2' AS [Split], 
    CAST([Id_Ccms] AS BIGINT) AS IdCCMS,
    CASE
        WHEN [TeamXSXC] IS NOT NULL AND [TeamXSXC] <> '' AND [SplitII] <> [TeamXSXC] THEN [TeamXSXC]
        ELSE [SplitII]
    END AS Modelo
INTO #TempHeadCount
FROM [Kestrel Telecom].[dbo].[tbHeadCountMass] WITH(NOLOCK)
WHERE TRY_CAST([FechaCarga] AS DATE) = @FechaCarga
  AND [Acm] IN ('Ops_Member_1197', 'Ops_Member_1225')
  AND [Id_Ccms] IS NOT NULL;

CREATE CLUSTERED INDEX CIX_TempHC ON #TempHeadCount(Usuario);
CREATE NONCLUSTERED INDEX NIX_TempHC_IdCCMS ON #TempHeadCount(IdCCMS);

-- =========================================================================================
-- 2. INYECCIÓN MANUAL: ADHERENCIA Y ADHERENCIA ÁCIDO (OCTUBRE 2026 - 177 AGENTES)
-- =========================================================================================
SELECT 
    CAST(BmsId AS BIGINT) AS IdCCMS,
    CAST(ADH_VDF AS DECIMAL(18,4)) AS ADH_VDF,
    CAST(ADH_Acido_VDF AS DECIMAL(18,4)) AS ADH_Acido_VDF
INTO #TempADH_Manual
FROM (VALUES
    (3616211, 0.0000, 0.1975) -- Julian Muñoz (Ops_Member_1247),
    (5638255, 0.1238, 0.1735) -- María Aguillon (Ops_Member_1247),
    (5966337, 0.0049, 0.0765) -- Ruben Garcia (Ops_Member_1247),
    (5989055, 0.0825, 0.2140) -- Jean Sanchez (Ops_Member_1247),
    (6105357, 0.1900, 0.2397) -- Maria Hernández (Ops_Member_1247),
    (6105406, 0.1848, 0.2103) -- Andrés Villafañe (Ops_Member_1247),
    (6185720, 0.0213, 0.1376) -- Jesus Garcia (Ops_Member_1247),
    (6200895, 0.0284, 0.0884) -- Adrian Molina (Ops_Member_1247),
    (6215675, 0.0051, 0.0656) -- Andres Ducuara (Ops_Member_1247),
    (6302315, 0.1857, 0.4020) -- Daniel Vanegas (Ops_Member_1247),
    (6314526, 0.0569, 0.1318) -- Juan Alarcon (Ops_Member_1247),
    (6327130, 0.0804, 0.1420) -- Erika Arango (Ops_Member_1247),
    (6359049, 0.0459, 0.3477) -- Jose Cardenas (Ops_Member_1247),
    (6458237, 0.0806, 0.1812) -- Hollman Avila (Ops_Member_1247),
    (6455367, 0.1379, 0.2419) -- David Torres (Ops_Member_1247),
    (5011009, 0.0332, 0.0881) -- Jose Herrera (Ops_Member_1215),
    (5557442, 0.0196, 0.0708) -- David Ramos (Ops_Member_1215),
    (5971532, 0.1026, 0.2924) -- Ingry Carrillo (Ops_Member_1215),
    (6357869, 0.0000, 1.0000) -- Juan Pereira (Ops_Member_1215),
    (6358966, 0.1770, 0.1924) -- Jenifer Lopez (Ops_Member_1215),
    (6404887, 0.1700, 0.4220) -- Juan Arango (Ops_Member_1215),
    (6450721, 0.0000, 0.0186) -- Steisy Barrera (Ops_Member_1215),
    (6450714, 0.0000, 0.0521) -- Jessica Castillo (Ops_Member_1215),
    (6450716, 0.0154, 0.0747) -- Valerin Escobar (Ops_Member_1215),
    (6267715, 0.1408, 0.3279) -- Maria Gomez (Ops_Member_1215),
    (6450718, 0.0394, 0.2649) -- Matthew Hernández (Ops_Member_1215),
    (6404905, 0.1550, 0.1956) -- Daniel Polania (Ops_Member_1215),
    (6449278, 0.0198, 0.0702) -- Sara Reyes (Ops_Member_1215),
    (4965811, 0.0098, 0.0957) -- Johan Villamil (Ops_Member_1215),
    (6458129, 0.0352, 0.1134) -- Juan Sichaca (Ops_Member_1215),
    (6314529, 0.3365, 0.5991) -- Yesica Gutiérrez (Ops_Member_1215),
    (6466710, 0.0104, 0.1619) -- Maria Jaramillo (Ops_Member_1215),
    (6466716, 0.0000, 0.1119) -- Jenny Rodríguez (Ops_Member_1215),
    (5910359, 0.2453, 0.3987) -- Juan Sanchez (Ops_Member_1254),
    (6033780, 0.0148, 0.0663) -- Jhoseph Hernandez (Ops_Member_1254),
    (6219026, 0.0000, 0.0835) -- Kaleth Martinez (Ops_Member_1254),
    (6357872, 0.0667, 0.1451) -- Sebastián Jiménez (Ops_Member_1254),
    (6359073, 0.0000, 0.0369) -- Andrew Herrera (Ops_Member_1254),
    (6359122, 0.0488, 0.0963) -- Leydi Torres (Ops_Member_1254),
    (6359146, 0.0296, 0.0851) -- Julian Bermudez (Ops_Member_1254),
    (6359167, 0.0190, 0.1182) -- Juliana Díaz (Ops_Member_1254),
    (6359168, 0.0000, 0.0559) -- Kelly Ramírez (Ops_Member_1254),
    (6392630, 0.2137, 0.5503) -- Lina Lopez (Ops_Member_1254),
    (6392638, 0.0099, 0.0607) -- Sergio Castillo (Ops_Member_1254),
    (6398472, 0.0784, 0.2134) -- Adelaida Rodriguez (Ops_Member_1254),
    (6404866, 0.0050, 0.0920) -- Danna Herrera (Ops_Member_1254),
    (6458152, 0.2286, 0.3245) -- Nicolas Herrera (Ops_Member_1254),
    (6458734, 0.0049, 0.1066) -- Valeria Carrascal (Ops_Member_1254),
    (6458151, 0.0049, 0.0573) -- Stephany Fandiño (Ops_Member_1254),
    (6454092, 0.0000, 0.0934) -- Sergio Fernandez (Ops_Member_1254),
    (6454093, 0.4571, 0.4485) -- Juan Santafe (Ops_Member_1254),
    (6290624, 0.1940, 0.2500) -- John Quintero (Ops_Member_1254),
    (5944144, 0.1281, 0.2098) -- Geraldine Estrada (Ops_Member_1194),
    (5972237, 0.0000, 0.9375) -- Ops_Member_1178 (Ops_Member_1194),
    (6066439, 0.0343, 0.1895) -- Osiris Velandia (Ops_Member_1194),
    (6184391, 0.0000, 0.0134) -- Jean Garibello (Ops_Member_1194),
    (6184540, 0.1508, 0.3694) -- Liset Ramírez (Ops_Member_1194),
    (6199485, 0.0874, 0.2575) -- Juan Mestra (Ops_Member_1194),
    (6387503, 0.0099, 0.0552) -- Brayan Ospina (Ops_Member_1194),
    (6392678, 0.0379, 0.0575) -- Jeison Tangarife (Ops_Member_1194),
    (6397184, 0.0345, 0.0858) -- Nicol Medina (Ops_Member_1194),
    (6401236, 0.1535, 0.1955) -- Mairyn Rueda (Ops_Member_1194),
    (6404878, 0.0198, 0.0534) -- Karen Guiza (Ops_Member_1194),
    (6458748, 0.0000, 0.0322) -- Yofry Alonso (Ops_Member_1194),
    (6453856, 0.0190, 0.0883) -- Mario Cantor (Ops_Member_1194),
    (6458190, 0.0394, 0.0693) -- Hayder Molina (Ops_Member_1194),
    (6455365, 0.0379, 0.1838) -- Andres Payares (Ops_Member_1194),
    (6454080, 0.0521, 0.1921) -- Derly Rojas (Ops_Member_1194),
    (6454089, 0.3000, 0.3729) -- Jhon Rojas (Ops_Member_1194),
    (6466733, 0.0048, 0.1029) -- Sebastian Carabali (Ops_Member_1194),
    (5665029, 0.1469, 0.2294) -- José Alarcón (Ops_Member_1272),
    (5867400, 0.0103, 0.1804) -- Yesica Florez (Ops_Member_1272),
    (5989040, 0.0000, 0.0000) -- Gabriela Delgado (Ops_Member_1272),
    (5997998, 0.0238, 0.1430) -- Brayan Campos (Ops_Member_1272),
    (6012599, 0.0048, 0.1060) -- Neiser Hernandez (Ops_Member_1272),
    (6040203, 0.0891, 0.1675) -- Carlos Niño (Ops_Member_1272),
    (6237604, 0.0800, 0.4012) -- Laura Salina (Ops_Member_1272),
    (6237636, 0.1962, 0.6036) -- Juan Cardona (Ops_Member_1272),
    (6299773, 0.0693, 0.2109) -- Jonnathan Meneses (Ops_Member_1272),
    (6308939, 0.0435, 0.0864) -- Gabriela Arboleda (Ops_Member_1272),
    (6357789, 0.1443, 0.3955) -- Estevan Ortiz (Ops_Member_1272),
    (6401312, 0.0392, 0.1545) -- Cristofer Guerrero (Ops_Member_1272),
    (6404879, 0.0000, 0.0414) -- Natalia Mojica (Ops_Member_1272),
    (6434722, 0.2415, 0.3321) -- Karen Ortiz (Ops_Member_1272),
    (6423384, 0.1154, 0.1964) -- Jhonathan Morales (Ops_Member_1272),
    (6431834, 0.0558, 0.0865) -- Mayckol Cano (Ops_Member_1272),
    (6431590, 0.1238, 0.2383) -- Juan Jiménez (Ops_Member_1272),
    (6431569, 0.0000, 0.1232) -- Luna Sanchez (Ops_Member_1272),
    (6466466, 0.0465, 0.1845) -- Yuri Trujillo (Ops_Member_1272),
    (5353005, 0.1569, 0.4087) -- Geidi Jaimes (Ops_Member_1212),
    (5861702, 0.0750, 0.2803) -- Juan Bonces (Ops_Member_1212),
    (6213576, 0.1520, 0.3770) -- Maria Laverde (Ops_Member_1212),
    (6313231, 0.0343, 0.1003) -- Juan Gonzalez (Ops_Member_1212),
    (6404875, 0.2010, 0.3042) -- Sebastián Molina (Ops_Member_1212),
    (6459669, 0.0156, 0.0355) -- Jhon Carvajal (Ops_Member_1212),
    (6450717, 0.0000, 0.0454) -- Samuel Arenas (Ops_Member_1212),
    (6449274, 0.1327, 0.2882) -- Yessica Galeano (Ops_Member_1212),
    (6449267, 0.0000, 0.0396) -- Paula Garzon (Ops_Member_1212),
    (6450336, 0.0147, 0.0652) -- Ops_Member_1173 (Ops_Member_1212),
    (6449286, 0.0050, 0.0311) -- Julián Velazco (Ops_Member_1212),
    (6458150, 0.0000, 0.1117) -- Edwin Gomez (Ops_Member_1212),
    (6454094, 0.0190, 0.0428) -- Eduardo Anzola (Ops_Member_1212),
    (6458126, 0.0000, 0.1452) -- Luisa Oyola (Ops_Member_1212),
    (6454090, 0.0204, 0.1739) -- Juan Rojas (Ops_Member_1212),
    (6457114, 0.0099, 0.0495) -- Ops_Member_1276 (Ops_Member_1212),
    (6466729, 0.0690, 0.0200) -- Fabián Gutiérrez (Ops_Member_1212),
    (6467490, 0.0686, 0.2428) -- Edwin Martínez (Ops_Member_1212),
    (5852481, 0.0152, 0.1829) -- Ops_Member_1227 (Ops_Member_1140),
    (5901033, 0.0103, 0.0344) -- Ops_Member_1239 (Ops_Member_1140),
    (6045149, 0.0048, 0.0851) -- Ops_Member_1169 (Ops_Member_1140),
    (6045155, 0.0404, 0.2313) -- Ops_Member_1240 (Ops_Member_1140),
    (6054636, 0.1294, 0.2680) -- Mateo Rodríguez (Ops_Member_1140),
    (6200902, 0.0950, 0.1519) -- Ops_Member_1281 (Ops_Member_1140),
    (6278966, 0.0900, 0.1887) -- Ops_Member_1238 (Ops_Member_1140),
    (6392551, 0.0857, 0.2932) -- Ops_Member_1288 (Ops_Member_1140),
    (6392692, 0.0335, 0.0699) -- Ops_Member_1200 (Ops_Member_1140),
    (6394123, 0.0462, 0.0699) -- Ops_Member_1165 (Ops_Member_1140),
    (6396999, 0.0000, 0.1532) -- Ops_Member_1249 (Ops_Member_1140),
    (6397435, 0.0874, 0.1053) -- Nicol Cuesta (Ops_Member_1140),
    (6458271, 0.1872, 0.3648) -- Ops_Member_1224 (Ops_Member_1140),
    (6458658, 0.0048, 0.0199) -- Yari Hernández (Ops_Member_1140),
    (6455353, 0.0000, 0.0305) -- Mayerly Murillo (Ops_Member_1140),
    (6458660, 0.0143, 0.0923) -- Ops_Member_1262 (Ops_Member_1140),
    (6458659, 0.0051, 0.0508) -- Ops_Member_1198 (Ops_Member_1140),
    (5303250, 0.0047, 0.1504) -- Karol Parra (Ops_Member_1140),
    (5853902, 0.0392, 0.0933) -- Francisco Lopez (Ops_Member_1213),
    (6024905, 0.0050, 0.0840) -- Leidy Espejo (Ops_Member_1213),
    (6033733, 0.0629, 0.3174) -- Edwar Bernal (Ops_Member_1213),
    (6071218, 0.0743, 0.1112) -- Luis Matute (Ops_Member_1213),
    (6309292, 0.3824, 0.5322) -- Juan Contreras (Ops_Member_1213),
    (6313216, 0.0000, 0.0562) -- Layis Miranda (Ops_Member_1213),
    (6313223, 0.0842, 0.2460) -- Nicolle Castro (Ops_Member_1213),
    (6401320, 0.0049, 0.1902) -- Ops_Member_1267 (Ops_Member_1213),
    (6459671, 0.3816, 0.4554) -- Ops_Member_1255 (Ops_Member_1213),
    (6458225, 0.0591, 0.2710) -- Johhan Mogollon (Ops_Member_1213),
    (6328634, 0.1754, 0.0957) -- Johan Sánchez (Ops_Member_1213),
    (6459670, 0.5166, 0.9214) -- Jonathan Sua (Ops_Member_1213),
    (6453853, 0.0443, 0.0673) -- Lizeth Figueroa (Ops_Member_1213),
    (6458665, 0.0142, 0.0572) -- Camilo Vega (Ops_Member_1213),
    (6459668, 0.0000, 0.0946) -- Maria Torres (Ops_Member_1213),
    (6075729, 0.1063, 0.3018) -- Ops_Member_1226 (Ops_Member_1213),
    (6327102, 0.0047, 0.0655) -- Francy Plazas (Ops_Member_1213),
    (6470133, 0.0049, 0.0509) -- Nicole Segovia (Ops_Member_1213),
    (6466724, 0.0746, 0.3355) -- Heidy Velasco (Ops_Member_1213),
    (5910050, 0.0000, 0.0758) -- Ops_Member_1234 (Ops_Member_1242),
    (6095656, 0.0550, 0.1595) -- Juan Muñoz (Ops_Member_1242),
    (6237495, 0.1106, 0.3256) -- Luis Mejia (Ops_Member_1242),
    (6237599, 0.1287, 0.2387) -- Ops_Member_1279 (Ops_Member_1242),
    (6333401, 0.3750, 0.7340) -- María Sarmiento (Ops_Member_1242),
    (6339710, 0.0000, 0.0243) -- Lily Chaparro (Ops_Member_1242),
    (6339857, 0.0386, 0.0813) -- Ops_Member_1084 (Ops_Member_1242),
    (6392628, 0.4200, 0.4371) -- Miguel Galindo (Ops_Member_1242),
    (6431610, 0.0000, 0.0493) -- Natalia Acosta (Ops_Member_1242),
    (6458189, 0.1691, 0.2075) -- Lizbeth Bernal (Ops_Member_1242),
    (6458229, 0.1981, 0.3236) -- Nicolle Contreras (Ops_Member_1242),
    (6459674, 0.1350, 0.1901) -- Merlinda Freyle (Ops_Member_1242),
    (6458170, 0.0784, 0.1949) -- Luz Duque (Ops_Member_1242),
    (6458128, 0.0561, 0.0752) -- Ops_Member_1184 (Ops_Member_1242),
    (6466744, 0.0711, 0.0788) -- Luisa Caicedo (Ops_Member_1242),
    (6466709, 0.0332, 0.1435) -- Laura Callejas (Ops_Member_1242),
    (6466465, 0.0047, 0.0863) -- Ops_Member_1208 (Ops_Member_1242),
    (4975504, 0.0412, 0.0999) -- Ever Alarcon (Ops_Member_1204),
    (5745933, 0.0000, 0.1049) -- Paula Segura (Ops_Member_1204),
    (6179375, 0.0900, 0.1860) -- Juan Bejarano (Ops_Member_1204),
    (6200892, 0.0000, 0.0660) -- Mariana Quintero (Ops_Member_1204),
    (6458263, 0.0095, 0.0823) -- Jhonatan Ching (Ops_Member_1204),
    (6312878, 0.0810, 0.1168) -- Ops_Member_1268 (Ops_Member_1204),
    (6461065, 0.0476, 0.1778) -- Nicole Lechuga (Ops_Member_1204),
    (6459673, 0.0792, 0.1013) -- Ops_Member_1172 (Ops_Member_1204),
    (6458186, 0.0000, 0.0510) -- Ops_Member_1137 (Ops_Member_1204),
    (6459675, 0.0853, 0.1995) -- Nicolle Castillo (Ops_Member_1204),
    (6459676, 0.1754, 0.2818) -- Samuel Otero (Ops_Member_1204),
    (6455369, 0.1524, 0.2504) -- Leidy Castro (Ops_Member_1204),
    (6458145, 0.0887, 0.1802) -- Juan Brango (Ops_Member_1204),
    (6454088, 0.0048, 0.1009) -- Erik Garzón (Ops_Member_1204),
    (6466723, 0.0417, 0.1796) -- Solange Rios (Ops_Member_1204),
    (6469680, 0.1350, 0.3273) -- Juan Gualdrón (Ops_Member_1204)
) AS T(BmsId, ADH_VDF, ADH_Acido_VDF);

CREATE CLUSTERED INDEX CIX_TempADH ON #TempADH_Manual(IdCCMS);

-- =========================================================================================
-- 3. EXTRACCIÓN DE LLAMADAS CONTESTADAS Y AHT (COLA CBU_NLM_Mass_General_2_THub)
-- =========================================================================================
SELECT
    b.IdCCMS,
    SUM(a.contestadas) AS TotalContestadas,
    CAST(SUM(a.AHT * a.contestadas) * 1.0 / NULLIF(SUM(a.contestadas), 0) AS DECIMAL(18,4)) AS AHT_Obtenido,
    COUNT(DISTINCT CAST(a.Fecha AS DATE)) AS Dias_Activos
INTO #TempLlamadas
FROM [WFM CMS].[dbo].[tbGenesysLlamadasAgenteCola30Min] a WITH(NOLOCK)
INNER JOIN #TempHeadCount b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(a.Agente))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(a.Agente))) 
    END
) = b.Usuario
WHERE a.Fecha >= @BeginPeriod AND a.Fecha < @NextDayAfterEnd
  AND REPLACE(a.Cola, 'VQ_', '') IN ('CBU_NLM_Mass_General_2_THub')
GROUP BY b.IdCCMS;

CREATE CLUSTERED INDEX CIX_TempLlam ON #TempLlamadas(IdCCMS);

-- =========================================================================================
-- 4. EXTRACCIÓN DE TRANSFERENCIAS
-- =========================================================================================
SELECT
    b.IdCCMS,
    COUNT(*) * 1.0 AS TotalTransferidas
INTO #TempTransferidas
FROM [Kestrel Telecom].[dbo].[tbTelco_ClientTransferenciaBajas] a WITH(NOLOCK)
INNER JOIN #TempHeadCount b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(a.LoginOrigen))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(a.LoginOrigen))) 
    END
) = b.Usuario
WHERE a.InicioLlamada >= @BeginPeriod AND a.InicioLlamada < @NextDayAfterEnd
  AND a.ColaOrigen IN ('CBU_NLM_Mass_General_2_THub')
GROUP BY b.IdCCMS;

CREATE CLUSTERED INDEX CIX_TempTrans ON #TempTransferidas(IdCCMS);

-- =========================================================================================
-- 5. EXTRACCIÓN DE FCR 7D
-- =========================================================================================
SELECT
    b.IdCCMS,
    CAST((1.0 - SUM(CASE WHEN a.Cola IN ('CBU_NLM_Mass_General_2_THub') THEN a.Rellviidmulti ELSE 0 END) * 1.0 / 
         NULLIF(SUM(CASE WHEN a.Cola IN ('CBU_NLM_Mass_General_2_THub') THEN a.Llamadasmulti ELSE 0 END), 0)) AS DECIMAL(18,4)) AS FCR7D_VDF
INTO #TempFCR
FROM [Kestrel Telecom].[dbo].[tbMultichannelIntegrado] a WITH(NOLOCK)
INNER JOIN #TempHeadCount b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(a.Agente))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(a.Agente))) 
    END
) = b.Usuario
WHERE a.Creationdate >= @BeginPeriod AND a.Creationdate < @NextDayAfterEnd
GROUP BY b.IdCCMS;

CREATE CLUSTERED INDEX CIX_TempFCR ON #TempFCR(IdCCMS);

-- =========================================================================================
-- 6. EXTRACCIÓN DE MALAS PRAXIS (MODIFICADOR 4)
-- =========================================================================================
SELECT 
    CAST(mp.[Bmsid] AS BIGINT) AS IdCCMS,
    SUM(CASE WHEN CAST(mp.[Malapraxis] AS INT) = 1 THEN 1 ELSE 0 END) AS Malapraxis
INTO #TempMalasPraxis
FROM [Kestrel Telecom].[dep].[tbmalaspraxisVDF] AS mp WITH(NOLOCK)
INNER JOIN #TempHeadCount hc ON CAST(mp.[Bmsid] AS BIGINT) = hc.IdCCMS
WHERE TRY_CAST(mp.[Timestamp] AS DATE) >= @BeginPeriod AND TRY_CAST(mp.[Timestamp] AS DATE) <= @EndPeriod
GROUP BY CAST(mp.[Bmsid] AS BIGINT);

CREATE CLUSTERED INDEX CIX_TempMP ON #TempMalasPraxis(IdCCMS);

-- =========================================================================================
-- 7. TABLA TEMPORAL: MOVIMIENTOS OT COLOR (DELTA Y VENTAS IGUAL A IGUAL / FUERA INGENIO)
-- FILTRO ESPECÍFICO PARA UNIT_A 2: SFID LIKE '%DTUAT703%'
-- =========================================================================================
SELECT 
    b.IdCCMS,
    AVG(CASE WHEN A.NBA_TYPE LIKE '%IGUAL%' THEN TRY_CONVERT(FLOAT, A.DELTA) END) AS Delta_VDF,
    NULLIF(SUM(CASE WHEN A.NBA_TYPE LIKE '%IGUAL%' AND A.NBA_TYPE_ING LIKE '%IGUAL%' AND A.COLOR_CALIDUS = 'AMARILLO' THEN 1 ELSE 0 END), 0) AS Ventas_Amarillo_Igual,
    NULLIF(SUM(CASE WHEN A.NBA_TYPE LIKE '%IGUAL%' AND A.NBA_TYPE_ING LIKE '%IGUAL%' AND A.COLOR_CALIDUS = 'AZUL' THEN 1 ELSE 0 END), 0) AS Ventas_Azul_Igual,
    NULLIF(SUM(CASE WHEN (A.NBA_TYPE LIKE '%IGUAL%' OR A.NBA_TYPE LIKE '%SVA%') AND A.NBA_TYPE_ING LIKE '%IGUAL%' AND A.COLOR_CALIDUS = 'VERDE' THEN 1 ELSE 0 END), 0) AS Ventas_Verde_Igual,
    NULLIF(SUM(CASE WHEN A.NBA_TYPE LIKE '%SVA%' AND A.ING_ACEPTA = 0 AND A.COLOR_CALIDUS = 'VERDE' THEN 1 ELSE 0 END), 0) AS Ventas_Fuera_Ingenio_Verde_Movil
INTO #TempMovimientosOT
FROM [Kestrel Telecom].[dbo].[tbMovimientosOTColor] AS A WITH(NOLOCK)
INNER JOIN #TempHeadCount b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(A.NUM_OT_PADRE_LOGIN))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(A.NUM_OT_PADRE_LOGIN))) 
    END
) = b.Usuario
WHERE A.NUM_OT_PADRE_FI >= @BeginPeriod AND A.NUM_OT_PADRE_FI < @NextDayAfterEnd
  AND A.SFID LIKE '%DTUAT703%'
GROUP BY b.IdCCMS;

CREATE CLUSTERED INDEX CIX_TempOT ON #TempMovimientosOT(IdCCMS);

-- =========================================================================================
-- 8. TABLA TEMPORAL: VENTAS BLINDAJES (DESCUENTO)
-- FILTRO ESPECÍFICO PARA UNIT_A 2: SFID LIKE '%DTUAT703%'
-- =========================================================================================
SELECT 
    b.IdCCMS,
    COUNT(1) AS Blindajes_VDF
INTO #TempVentasBlindajes
FROM [Kestrel Telecom].[dbo].[tbMassBlindajes] AS A WITH(NOLOCK)
INNER JOIN #TempHeadCount b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(A.usuario_creador))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(A.usuario_creador))) 
    END
) = b.Usuario
WHERE A.SFID LIKE '%DTUAT703%'
  AND A.Tipo_Blindaje = 'DESCUENTO'
  AND A.fecha_ins >= @BeginPeriod AND A.fecha_ins < @NextDayAfterEnd
GROUP BY b.IdCCMS;

CREATE CLUSTERED INDEX CIX_TempVB ON #TempVentasBlindajes(IdCCMS);

-- =========================================================================================
-- 9. TABLA TEMPORAL: VENTAS NETAS (FIJO, MOVIL, ALTAS TV, CANJES, MIGRACIONES, BARES, VF CARE)
-- FILTRO ESPECÍFICO PARA UNIT_A 2: SFID LIKE '%DTUAT703%' (SIN REFERENCIA A COLUMNA INEXISTENTE 'COLOR')
-- =========================================================================================
SELECT 
    b.IdCCMS,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('NEBA', 'FIBRA') THEN 1 ELSE 0 END), 0) AS Ventas_Fijo_Color,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('VOZ') THEN 1 ELSE 0 END), 0) AS Ventas_Color_Movil,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('TV', 'TV Paquete') AND A.Subtipo = 'Alta' AND A.Plan_tarifa NOT LIKE '%Dazn%' THEN 1 ELSE 0 END), 0) AS Ventas_Color_Altas_TV,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('CANJES POS') THEN 1 ELSE 0 END), 0) AS Ventas_Canje,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('MIGRASV') THEN 1 ELSE 0 END), 0) AS Ventas_Migracion,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('VF_CARE', 'VF Care') THEN 1 ELSE 0 END), 0) AS Ventas_VFCare,
    NULLIF(SUM(CASE WHEN A.Tipo IN ('Horeca') THEN 1 ELSE 0 END), 0) AS Ventas_TV_Bares,
    NULLIF(SUM(CASE WHEN A.Plan_tarifa LIKE '%Dazn%' THEN 1 ELSE 0 END), 0) AS Venta_TV_Pack
INTO #TempVentasNetas
FROM [Kestrel Telecom].[dbo].[tbMassNetas] AS A WITH(NOLOCK)
INNER JOIN #TempHeadCount b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(A.[Login]))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(A.[Login]))) 
    END
) = b.Usuario
WHERE A.Fecha_ins >= @BeginPeriod AND A.Fecha_ins < @NextDayAfterEnd
  AND A.Sfid LIKE '%DTUAT703%'
GROUP BY b.IdCCMS;

CREATE CLUSTERED INDEX CIX_TempVN ON #TempVentasNetas(IdCCMS);

-- =========================================================================================
-- 10. FUSIÓN BASE (HeadCount como Tabla Maestra)
-- =========================================================================================
SELECT 
    hc.IdCCMS,
    hc.[Split],
    hc.Modelo,
    
    -- GATEWAY
    adh.ADH_VDF,
    
    -- UMBRALES
    fcr.FCR7D_VDF,
    ll.AHT_Obtenido,
    adh.ADH_Acido_VDF AS Pct_ADH_Acido_VDF,
    
    -- MODIFICADORES
    ISNULL(mp.Malapraxis, 0) AS Mala_Praxis_VDF,
    
    -- OPERATIVOS / VOLUMETRICOS
    ISNULL(ll.TotalContestadas, 0) AS Llamadas_Contestadas,
    CASE 
        WHEN ISNULL(ll.TotalContestadas, 0) = 0 THEN 0 
        ELSE CAST(ISNULL(tr.TotalTransferidas, 0) * 1.0 / ll.TotalContestadas AS DECIMAL(18,4))
    END AS TX_Obtenido,
    mot.Delta_VDF,

    -- PAGO UNITARIO: VENTAS (tbMovimientosOTColor, tbMassBlindajes, tbMassNetas)
    COALESCE(mot.Ventas_Amarillo_Igual, 0) AS Ventas_Amarillo_Igual,
    COALESCE(mot.Ventas_Azul_Igual, 0) AS Ventas_Azul_Igual,
    COALESCE(mot.Ventas_Verde_Igual, 0) AS Ventas_Verde_Igual,
    COALESCE(mot.Ventas_Fuera_Ingenio_Verde_Movil, 0) AS Ventas_Fuera_Ingenio_Verde_Movil,
    COALESCE(vb.Blindajes_VDF, 0) AS Ventas_Blindajes,
    COALESCE(vn.Ventas_Fijo_Color, 0) AS Ventas_Fijo_Color,
    COALESCE(vn.Ventas_Color_Movil, 0) AS Ventas_Color_Movil,
    COALESCE(vn.Ventas_Color_Altas_TV, 0) AS Ventas_Color_Altas_TV,
    COALESCE(vn.Ventas_Canje, 0) AS Ventas_Canje,
    COALESCE(vn.Ventas_Migracion, 0) AS Ventas_Migracion,
    COALESCE(vn.Ventas_VFCare, 0) AS Ventas_VFCare,
    COALESCE(vn.Ventas_TV_Bares, 0) AS Ventas_TV_Bares,
    COALESCE(vn.Venta_TV_Pack, 0) AS Venta_TV_Pack

INTO #TempMapeoBase
FROM #TempHeadCount hc
LEFT JOIN #TempADH_Manual adh ON hc.IdCCMS = adh.IdCCMS
LEFT JOIN #TempLlamadas ll ON hc.IdCCMS = ll.IdCCMS
LEFT JOIN #TempTransferidas tr ON hc.IdCCMS = tr.IdCCMS
LEFT JOIN #TempFCR fcr ON hc.IdCCMS = fcr.IdCCMS
LEFT JOIN #TempMalasPraxis mp ON hc.IdCCMS = mp.IdCCMS
LEFT JOIN #TempMovimientosOT mot ON hc.IdCCMS = mot.IdCCMS
LEFT JOIN #TempVentasBlindajes vb ON hc.IdCCMS = vb.IdCCMS
LEFT JOIN #TempVentasNetas vn ON hc.IdCCMS = vn.IdCCMS;

-- =========================================================================================
-- 11. DESPIVOTAR RESULTADOS (LOB: MASS_NLM_2 / SUBLOB: NLM_2)
-- =========================================================================================
SELECT 
    @BeginPeriod AS BeginPeriod,
    @EndPeriod AS EndPeriod,
    'NovaCore BPO' AS Country,
    'OffShore' AS Market,
    'Kestrel Telecom' AS Client,
    'MASS_NLM_2' AS LobName,
    'NLM_2' AS SubLobName,
    M.Modelo AS Modelo,
    CAST(M.IdCCMS AS BIGINT) AS CcmsID, 
    Unpivoted.KpiName,
    Unpivoted.Score
FROM #TempMapeoBase M
CROSS APPLY (
    VALUES 
        -- 1. GATEWAY
        ('ADH_VDF',                                CAST(M.ADH_VDF AS DECIMAL(18,4))),

        -- 2. UMBRALES
        ('FCR7D_VDF',                              CAST(M.FCR7D_VDF AS DECIMAL(18,4))),
        ('AHT_VDF',                                CAST(M.AHT_Obtenido AS DECIMAL(18,4))),
        ('% ADH__Acido_VDF',                       CAST(M.Pct_ADH_Acido_VDF AS DECIMAL(18,4))),

        -- 3. MODIFICADORES
        ('Mala Praxis_VDF',                        CAST(M.Mala_Praxis_VDF AS DECIMAL(18,4))),

        -- 4. ACTIVIDAD Y EFICIENCIA OPERATIVA
        ('Llamadas Contestadas_VDF',               CAST(M.Llamadas_Contestadas AS DECIMAL(18,4))),
        ('TX_VDF',                                 CAST(M.TX_Obtenido AS DECIMAL(18,4))),
        ('Delta_VDF',                              CAST(M.Delta_VDF AS DECIMAL(18,4))),

        -- 5. PAGO UNITARIO: VENTAS FIJO X COLOR ($15,000)
        ('VENTAS AZUL FIJO X COLOR_VDF',           NULLIF(CAST(M.Ventas_Fijo_Color AS DECIMAL(18,4)), 0)),
        ('VENTAS VERDE  FIJO X COLOR_VDF',         NULLIF(CAST(M.Ventas_Fijo_Color AS DECIMAL(18,4)), 0)),
        ('VENTAS VERDE FIJO X COLOR_VDF',          NULLIF(CAST(M.Ventas_Fijo_Color AS DECIMAL(18,4)), 0)),
        ('VENTAS AMARILLO FIJO X COLOR_VDF',       NULLIF(CAST(M.Ventas_Fijo_Color AS DECIMAL(18,4)), 0)),
        ('Ventas Fijo x Color_VDF',                NULLIF(CAST(M.Ventas_Fijo_Color AS DECIMAL(18,4)), 0)),

        -- 6. PAGO UNITARIO: COLOR X MOVIL ($6,000)
        ('VENTAS AZUL COLOR X MOVIL _VDF',         NULLIF(CAST(M.Ventas_Color_Movil AS DECIMAL(18,4)), 0)),
        ('VENTAS FUERA DE INGENIO VERDE MOVIL_VDF', NULLIF(CAST(M.Ventas_Fuera_Ingenio_Verde_Movil AS DECIMAL(18,4)), 0)),
        ('VENTAS FUERA DE INGENIO VERDE SVA s_VDF', NULLIF(CAST(M.Ventas_Fuera_Ingenio_Verde_Movil AS DECIMAL(18,4)), 0)),
        ('VENTAS AMARILLO COLOR X MOVIL _VDF',     NULLIF(CAST(M.Ventas_Color_Movil AS DECIMAL(18,4)), 0)),
        ('Ventas Color x Movil _VDF',              NULLIF(CAST(M.Ventas_Color_Movil AS DECIMAL(18,4)), 0)),

        -- 7. PAGO UNITARIO: IGUAL A IGUAL ($8,000)
        ('Ventas Azul x Igual a igual_VDF',        NULLIF(CAST(M.Ventas_Azul_Igual AS DECIMAL(18,4)), 0)),
        ('Ventas Verde x Igual a igual_VDF',       NULLIF(CAST(M.Ventas_Verde_Igual AS DECIMAL(18,4)), 0)),
        ('Ventas Amarillo x Igual a igual_VDF',    NULLIF(CAST(M.Ventas_Amarillo_Igual AS DECIMAL(18,4)), 0)),

        -- 8. PAGO UNITARIO: PAQUETE Y ALTA TV ($2,000)
        ('VENTAS AZUL PAQUETE Y ALTA TV_VDF',      NULLIF(CAST(M.Ventas_Color_Altas_TV AS DECIMAL(18,4)), 0)),
        ('VENTAS VERDE PAQUETE Y ALTA TV_VDF',     NULLIF(CAST(M.Ventas_Color_Altas_TV AS DECIMAL(18,4)), 0)),
        ('VENTAS AMARILLO PAQUETE Y ALTA TV_VDF',  NULLIF(CAST(M.Ventas_Color_Altas_TV AS DECIMAL(18,4)), 0)),
        ('Ventas Color x Altas de TV_VDF',         NULLIF(CAST(M.Ventas_Color_Altas_TV AS DECIMAL(18,4)), 0)),

        -- 9. PAGO UNITARIO: SUBTIPOS DIRECTOS
        ('VENTAS CANJE_VDF',                       NULLIF(CAST(M.Ventas_Canje AS DECIMAL(18,4)), 0)),
        ('Ventas Color x Canje_VDF',               NULLIF(CAST(M.Ventas_Canje AS DECIMAL(18,4)), 0)),
        ('Migraciones Pre y Pos_VDF',              NULLIF(CAST(M.Ventas_Migracion AS DECIMAL(18,4)), 0)),
        ('Ventas Color x Migración pre a pos_VDF', NULLIF(CAST(M.Ventas_Migracion AS DECIMAL(18,4)), 0)),
        ('Vf Care_VDF',                            NULLIF(CAST(M.Ventas_VFCare AS DECIMAL(18,4)), 0)),
        ('VENTAS TV BARES_VDF',                    NULLIF(CAST(M.Ventas_TV_Bares AS DECIMAL(18,4)), 0)),
        ('Ventas Color x TV Bares_VDF',            NULLIF(CAST(M.Ventas_TV_Bares AS DECIMAL(18,4)), 0)),
        ('VENTAS BLINDAJES_VDF',                   NULLIF(CAST(M.Ventas_Blindajes AS DECIMAL(18,4)), 0)),
        ('Blindajes_VDF',                          NULLIF(CAST(M.Ventas_Blindajes AS DECIMAL(18,4)), 0)),
        ('Venta_TV Pack_VDF',                      NULLIF(CAST(M.Venta_TV_Pack AS DECIMAL(18,4)), 0))
) AS Unpivoted(KpiName, Score)
WHERE Unpivoted.Score IS NOT NULL
ORDER BY M.IdCCMS, Unpivoted.KpiName;
