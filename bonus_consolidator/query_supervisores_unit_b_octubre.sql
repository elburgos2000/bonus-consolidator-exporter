USE Kestrel Telecom;
SET NOCOUNT ON;
SET DATEFORMAT ymd;

-- =========================================================================================
-- PARAMETROS DE FECHA (OCTUBRE 2026 - SUPERVISORES MASS UNIT_A 2)
-- =========================================================================================
DECLARE @BeginPeriod DATE = '2026-10-01'; 
DECLARE @EndPeriod DATE = '2026-10-31'; 
DECLARE @FechaCarga DATE = '2026-10-01';
DECLARE @NextDayAfterEnd DATE = DATEADD(DAY, 1, @EndPeriod);

-- =========================================================================================
-- LIMPIEZA PREVENTIVA DE TABLAS TEMPORALES EN TEMPDB
-- =========================================================================================
IF OBJECT_ID('tempdb..#TempCoordinadores_ID') IS NOT NULL DROP TABLE #TempCoordinadores_ID;
IF OBJECT_ID('tempdb..#TempManual_Metrics') IS NOT NULL DROP TABLE #TempManual_Metrics;
IF OBJECT_ID('tempdb..#TempHeadCount_Agentes') IS NOT NULL DROP TABLE #TempHeadCount_Agentes;
IF OBJECT_ID('tempdb..#TempADH_Agentes_Raw') IS NOT NULL DROP TABLE #TempADH_Agentes_Raw;
IF OBJECT_ID('tempdb..#TempADH_Supervisor') IS NOT NULL DROP TABLE #TempADH_Supervisor;
IF OBJECT_ID('tempdb..#TempLlamadas_Sup') IS NOT NULL DROP TABLE #TempLlamadas_Sup;
IF OBJECT_ID('tempdb..#TempTransferidas_Sup') IS NOT NULL DROP TABLE #TempTransferidas_Sup;
IF OBJECT_ID('tempdb..#TempFCR_Sup') IS NOT NULL DROP TABLE #TempFCR_Sup;
IF OBJECT_ID('tempdb..#TempDelta_Sup') IS NOT NULL DROP TABLE #TempDelta_Sup;
IF OBJECT_ID('tempdb..#TempConsolidado_Final') IS NOT NULL DROP TABLE #TempConsolidado_Final;

-- =========================================================================================
-- 1. TABLA TEMPORAL: MAESTRO DE SUPERVISORES (10 TEAM LEADERS UNIT_A 2)
-- =========================================================================================
SELECT CAST(IdCCMS AS INT) AS IdCCMS_Coord, Supervisor, Citrix
INTO #TempCoordinadores_ID
FROM (VALUES
    (4792434, 'Ops_Member_1242', 'mustari'),
    (3013743, 'Ops_Member_1272', 'vcruzcr2'),
    (3143051, 'Ops_Member_1140', 'acastb9'),
    (1859670, 'Ops_Member_1212', 'wquinte3'),
    (974229,  'Ops_Member_1205', 'dgperdo2'),
    (805792,  'Ops_Member_1247', 'Asalceda'),
    (4618385, 'Ops_Member_1213', 'mrami185'),
    (3195323, 'Ops_Member_1204', 'rnarino2'),
    (5173665, 'Ops_Member_1194', 'jalva232'),
    (5666855, 'Ops_Member_1254', 'fortizg2')
) AS T(IdCCMS, Supervisor, Citrix);

CREATE CLUSTERED INDEX CIX_Coord ON #TempCoordinadores_ID(Supervisor);

-- =========================================================================================
-- 2. TABLA TEMPORAL: METRICAS MANUALES (ABS ACIDO Y BILLABLE_SYNC A NIVEL SUPERVISOR)
-- =========================================================================================
SELECT Supervisor, CAST(ABS_Acido AS DECIMAL(18,4)) AS ABS_Acido, CAST(BILLABLE_SYNC AS DECIMAL(18,4)) AS B2P_Obtenido
INTO #TempManual_Metrics
FROM (VALUES
    ('Ops_Member_1247',      0.2623, 0.6848),
    ('Ops_Member_1205',    0.4001, 0.6965),
    ('Ops_Member_1254',       0.1826, 0.7565),
    ('Ops_Member_1194',   0.2709, 0.7130),
    ('Ops_Member_1272',        0.1625, 0.7130),
    ('Ops_Member_1212',    0.4063, 0.6261),
    ('Ops_Member_1140', 0.1534, 0.7052),
    ('Ops_Member_1213',    0.2378, 0.6989),
    ('Ops_Member_1242',      0.2095, 0.6536),
    ('Ops_Member_1204',    0.4668, 0.4702)
) AS T(Supervisor, ABS_Acido, BILLABLE_SYNC);

CREATE CLUSTERED INDEX CIX_Manual ON #TempManual_Metrics(Supervisor);

-- =========================================================================================
-- 3. TABLA TEMPORAL: POBLACION BASE DE AGENTES (Ops_Member_1197 y Ops_Member_1225)
-- Blindaje activo: nherre12 / nherre13 unificados a nherre14 y normalizacion de supervisores
-- =========================================================================================
SELECT 
    Usuario,
    IdCCMS,
    Supervisor
INTO #TempHeadCount_Agentes
FROM (
    SELECT 
        CASE 
            WHEN LOWER(LTRIM(RTRIM([Usuario]))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
            ELSE LOWER(LTRIM(RTRIM([Usuario]))) 
        END AS Usuario,
        CAST([Id_Ccms] AS BIGINT) AS IdCCMS,
        CASE 
            WHEN [Coordinador] LIKE '%Maria%Ustariz%' OR [Coordinador] LIKE '%Maria%Robayo%' THEN 'Ops_Member_1242'
            WHEN [Coordinador] LIKE '%Victor%Cruz%' THEN 'Ops_Member_1272'
            WHEN [Coordinador] LIKE '%Andres%Castiblanco%' OR [Coordinador] LIKE '%Yeisson%Castiblanco%' THEN 'Ops_Member_1140'
            WHEN [Coordinador] LIKE '%Wilson%Quintero%' OR [Coordinador] LIKE '%Milena%Quintero%' THEN 'Ops_Member_1212'
            WHEN [Coordinador] LIKE '%Didacio%' THEN 'Ops_Member_1205'
            WHEN [Coordinador] LIKE '%Angie%Salcedo%' THEN 'Ops_Member_1247'
            WHEN [Coordinador] LIKE '%Michael%Ramirez%' OR [Coordinador] LIKE '%Manuel%Ramirez%' THEN 'Ops_Member_1213'
            WHEN [Coordinador] LIKE '%Reynaldo%Nari%' OR [Coordinador] LIKE '%Reyman%Murillo%' THEN 'Ops_Member_1204'
            WHEN [Coordinador] LIKE '%Jennifer%Alvarez%' OR [Coordinador] LIKE '%Jennifer%Navarro%' THEN 'Ops_Member_1194'
            WHEN [Coordinador] LIKE '%Faiver%Ortiz%' THEN 'Ops_Member_1254'
            ELSE [Coordinador]
        END AS Supervisor,
        ROW_NUMBER() OVER(
            PARTITION BY CASE WHEN LOWER(LTRIM(RTRIM([Usuario]))) IN ('nherre12', 'nherre13') THEN 'nherre14' ELSE LOWER(LTRIM(RTRIM([Usuario]))) END 
            ORDER BY (SELECT NULL)
        ) AS rn
    FROM [Kestrel Telecom].[dbo].[tbHeadCountMass] WITH(NOLOCK)
    WHERE TRY_CAST([FechaCarga] AS DATE) = @FechaCarga
      AND [Acm] IN ('Ops_Member_1197', 'Ops_Member_1225')
      AND [Usuario] IS NOT NULL
      AND [Id_Ccms] IS NOT NULL
) AS BaseHC
WHERE rn = 1;

CREATE CLUSTERED INDEX CIX_HCAg ON #TempHeadCount_Agentes(Usuario);
CREATE NONCLUSTERED INDEX NIX_HCAg_Sup ON #TempHeadCount_Agentes(Supervisor);
CREATE NONCLUSTERED INDEX NIX_HCAg_IdCCMS ON #TempHeadCount_Agentes(IdCCMS);

-- =========================================================================================
-- 4. TABLA TEMPORAL: INYECCION DE ADH CORREGIDA Y ACIDA (177 ASESORES MATCH DE TROPA)
-- =========================================================================================
SELECT 
    CAST(IdCCMS AS BIGINT) AS IdCCMS,
    TRY_CAST(ADH_CORREGIDA AS DECIMAL(18,6)) AS ADH_CORREGIDA,
    TRY_CAST(ADH_ACIDA AS DECIMAL(18,6)) AS ADH_ACIDA
INTO #TempADH_Agentes_Raw
FROM (VALUES
    (3616211, 0.974827, 0.689308) -- Julian Muñoz (Ops_Member_1247),
    (5638255, 0.743326, 0.578412) -- María Aguillon (Ops_Member_1247),
    (5966337, 0.977747, 0.830858) -- Ruben Garcia (Ops_Member_1247),
    (5989055, 0.902941, 0.653614) -- Jean Sanchez (Ops_Member_1247),
    (6105357, 0.866526, 0.682926) -- Maria Hernández (Ops_Member_1247),
    (6105406, 0.995952, 0.895238) -- Andrés Villafañe (Ops_Member_1247),
    (6185720, 0.977107, 0.812031) -- Jesus Garcia (Ops_Member_1247),
    (6200895, 0.966434, 0.833566) -- Adrian Molina (Ops_Member_1247),
    (6215675, 0.992930, 0.805480) -- Andres Ducuara (Ops_Member_1247),
    (6302315, 0.720118, 0.499248) -- Daniel Vanegas (Ops_Member_1247),
    (6314526, 0.897750, 0.760793) -- Juan Alarcon (Ops_Member_1247),
    (6327130, 0.915857, 0.781956) -- Erika Arango (Ops_Member_1247),
    (6359049, 0.888158, 0.540051) -- Jose Cardenas (Ops_Member_1247),
    (6458237, 0.902467, 0.767390) -- Hollman Avila (Ops_Member_1247),
    (6455367, 0.838024, 0.694635) -- David Torres (Ops_Member_1247),
    (5011009, 0.946009, 0.818299) -- Jose Herrera (Ops_Member_1215),
    (5557442, 0.995813, 0.888412) -- David Ramos (Ops_Member_1215),
    (5971532, 0.905280, 0.632523) -- Ingry Carrillo (Ops_Member_1215),
    (6357869, NULL, 0.000000) -- Juan Pereira (Ops_Member_1215),
    (6358966, 0.809597, 0.741357) -- Jenifer Lopez (Ops_Member_1215),
    (6404887, 0.933672, 0.648034) -- Juan Arango (Ops_Member_1215),
    (6450721, 0.994614, 0.908914) -- Steisy Barrera (Ops_Member_1215),
    (6450714, 0.984352, 0.880435) -- Jessica Castillo (Ops_Member_1215),
    (6450716, 0.943014, 0.842500) -- Valerin Escobar (Ops_Member_1215),
    (6267715, 0.804533, 0.612298) -- Maria Gomez (Ops_Member_1215),
    (6450718, 0.989799, 0.781346) -- Matthew Hernández (Ops_Member_1215),
    (6404905, 0.848113, 0.772341) -- Daniel Polania (Ops_Member_1215),
    (6449278, 0.975593, 0.856752) -- Sara Reyes (Ops_Member_1215),
    (4965811, 0.992953, 0.826652) -- Johan Villamil (Ops_Member_1215),
    (6458129, 0.959757, 0.818101) -- Juan Sichaca (Ops_Member_1215),
    (6314529, 0.781606, 0.672922) -- Yesica Gutiérrez (Ops_Member_1215),
    (6466710, 0.980390, 0.796418) -- Maria Jaramillo (Ops_Member_1215),
    (6466716, 0.993338, 0.779095) -- Jenny Rodríguez (Ops_Member_1215),
    (5910359, 0.858240, 0.718091) -- Juan Sanchez (Ops_Member_1254),
    (6033780, 0.983329, 0.833052) -- Jhoseph Hernandez (Ops_Member_1254),
    (6219026, 0.995330, 0.854490) -- Kaleth Martinez (Ops_Member_1254),
    (6357872, 0.811337, 0.669074) -- Sebastián Jiménez (Ops_Member_1254),
    (6359073, 0.995625, 0.898766) -- Andrew Herrera (Ops_Member_1254),
    (6359122, 0.977624, 0.829462) -- Leydi Torres (Ops_Member_1254),
    (6359146, 0.974149, 0.865119) -- Julian Bermudez (Ops_Member_1254),
    (6359167, 0.994878, 0.820639) -- Juliana Díaz (Ops_Member_1254),
    (6359168, 0.994467, 0.896087) -- Kelly Ramírez (Ops_Member_1254),
    (6392630, 0.594766, 0.358589) -- Lina Lopez (Ops_Member_1254),
    (6392638, 0.982916, 0.862573) -- Sergio Castillo (Ops_Member_1254),
    (6398472, 0.973533, 0.711168) -- Adelaida Rodriguez (Ops_Member_1254),
    (6404866, 0.946041, 0.778388) -- Danna Herrera (Ops_Member_1254),
    (6458152, 0.942752, 0.748386) -- Nicolas Herrera (Ops_Member_1254),
    (6458734, 0.972205, 0.855501) -- Valeria Carrascal (Ops_Member_1254),
    (6458151, 0.987685, 0.826378) -- Stephany Fandiño (Ops_Member_1254),
    (6454092, 0.961441, 0.859207) -- Sergio Fernandez (Ops_Member_1254),
    (6454093, 0.746486, 0.630557) -- Juan Santafe (Ops_Member_1254),
    (6290624, 0.870878, 0.731378) -- John Quintero (Ops_Member_1254),
    (5944144, 0.898973, 0.706417) -- Geraldine Estrada (Ops_Member_1194),
    (5972237, 0.242365, 0.071379) -- Ops_Member_1178 (Ops_Member_1194),
    (6066439, 0.954105, 0.739421) -- Osiris Velandia (Ops_Member_1194),
    (6184391, 0.933062, 0.867223) -- Jean Garibello (Ops_Member_1194),
    (6184540, 0.990233, 0.732919) -- Liset Ramírez (Ops_Member_1194),
    (6199485, 0.809182, 0.608394) -- Juan Mestra (Ops_Member_1194),
    (6387503, 0.985760, 0.829165) -- Brayan Ospina (Ops_Member_1194),
    (6392678, 0.864576, 0.741875) -- Jeison Tangarife (Ops_Member_1194),
    (6397184, 0.975642, 0.843733) -- Nicol Medina (Ops_Member_1194),
    (6401236, 0.886055, 0.802179) -- Mairyn Rueda (Ops_Member_1194),
    (6404878, 0.976792, 0.889278) -- Karen Guiza (Ops_Member_1194),
    (6458748, 0.986679, 0.882004) -- Yofry Alonso (Ops_Member_1194),
    (6453856, 0.970067, 0.847676) -- Mario Cantor (Ops_Member_1194),
    (6458190, 0.991674, 0.869857) -- Hayder Molina (Ops_Member_1194),
    (6455365, 0.984164, 0.848069) -- Andres Payares (Ops_Member_1194),
    (6454080, 0.852758, 0.648049) -- Derly Rojas (Ops_Member_1194),
    (6454089, 0.799149, 0.723479) -- Jhon Rojas (Ops_Member_1194),
    (6466733, 0.993876, 0.834832) -- Sebastian Carabali (Ops_Member_1194),
    (5665029, 0.909509, 0.669083) -- José Alarcón (Ops_Member_1272),
    (5867400, 0.982193, 0.720400) -- Yesica Florez (Ops_Member_1272),
    (5989040, NULL, NULL) -- Gabriela Delgado (Ops_Member_1272),
    (5997998, 0.975033, 0.767277) -- Brayan Campos (Ops_Member_1272),
    (6012599, 0.988140, 0.801310) -- Neiser Hernandez (Ops_Member_1272),
    (6040203, 0.903427, 0.765163) -- Carlos Niño (Ops_Member_1272),
    (6237604, 0.939101, 0.500105) -- Laura Salina (Ops_Member_1272),
    (6237636, 0.816527, 0.318148) -- Juan Cardona (Ops_Member_1272),
    (6299773, 0.986574, 0.736399) -- Jonnathan Meneses (Ops_Member_1272),
    (6308939, 0.865187, 0.782944) -- Gabriela Arboleda (Ops_Member_1272),
    (6357789, 0.917176, 0.592937) -- Estevan Ortiz (Ops_Member_1272),
    (6401312, 0.931610, 0.796406) -- Cristofer Guerrero (Ops_Member_1272),
    (6404879, 0.997418, 0.919075) -- Natalia Mojica (Ops_Member_1272),
    (6434722, 0.820884, 0.693156) -- Karen Ortiz (Ops_Member_1272),
    (6423384, 0.845176, 0.707365) -- Jhonathan Morales (Ops_Member_1272),
    (6431834, 0.935759, 0.859717) -- Mayckol Cano (Ops_Member_1272),
    (6431590, 0.910274, 0.766135) -- Juan Jiménez (Ops_Member_1272),
    (6431569, 0.995971, 0.746657) -- Luna Sanchez (Ops_Member_1272),
    (6466466, 0.979261, 0.664244) -- Yuri Trujillo (Ops_Member_1272),
    (5353005, 0.920839, 0.709122) -- Geidi Jaimes (Ops_Member_1212),
    (5861702, 0.808793, 0.552623) -- Juan Bonces (Ops_Member_1212),
    (6213576, 0.921349, 0.641600) -- Maria Laverde (Ops_Member_1212),
    (6313231, 0.973345, 0.808057) -- Juan Gonzalez (Ops_Member_1212),
    (6404875, 0.747629, 0.559562) -- Sebastián Molina (Ops_Member_1212),
    (6459669, 0.982747, 0.898519) -- Jhon Carvajal (Ops_Member_1212),
    (6450717, 0.996300, 0.906833) -- Samuel Arenas (Ops_Member_1212),
    (6449274, 0.862323, 0.547097) -- Yessica Galeano (Ops_Member_1212),
    (6449267, 0.988017, 0.896642) -- Paula Garzon (Ops_Member_1212),
    (6450336, 0.988387, 0.873284) -- Ops_Member_1173 (Ops_Member_1212),
    (6449286, 0.982812, 0.891809) -- Julián Velazco (Ops_Member_1212),
    (6458150, 0.857885, 0.708906) -- Edwin Gomez (Ops_Member_1212),
    (6454094, 0.972652, 0.883960) -- Eduardo Anzola (Ops_Member_1212),
    (6458126, 0.992743, 0.861620) -- Luisa Oyola (Ops_Member_1212),
    (6454090, 0.981160, 0.822142) -- Juan Rojas (Ops_Member_1212),
    (6457114, 0.988040, 0.910638) -- Ops_Member_1276 (Ops_Member_1212),
    (6466729, 0.886208, 0.852044) -- Fabián Gutiérrez (Ops_Member_1212),
    (6467490, 0.918736, 0.630939) -- Edwin Martínez (Ops_Member_1212),
    (5852481, 0.929058, 0.719257) -- Ops_Member_1227 (Ops_Member_1140),
    (5901033, 0.978000, 0.731345) -- Ops_Member_1239 (Ops_Member_1140),
    (6045149, 0.989553, 0.827865) -- Ops_Member_1169 (Ops_Member_1140),
    (6045155, 0.942420, 0.724795) -- Ops_Member_1240 (Ops_Member_1140),
    (6054636, 0.929816, 0.691400) -- Mateo Rodríguez (Ops_Member_1140),
    (6200902, 0.952693, 0.870946) -- Ops_Member_1281 (Ops_Member_1140),
    (6278966, 0.872095, 0.706027) -- Ops_Member_1238 (Ops_Member_1140),
    (6392551, 0.947927, 0.641283) -- Ops_Member_1288 (Ops_Member_1140),
    (6392692, 0.963840, 0.859022) -- Ops_Member_1200 (Ops_Member_1140),
    (6394123, 0.988099, 0.924777) -- Ops_Member_1165 (Ops_Member_1140),
    (6396999, 0.995184, 0.746427) -- Ops_Member_1249 (Ops_Member_1140),
    (6397435, 0.914710, 0.852349) -- Nicol Cuesta (Ops_Member_1140),
    (6458271, 0.843516, 0.643998) -- Ops_Member_1224 (Ops_Member_1140),
    (6458658, 0.993080, 0.916853) -- Yari Hernández (Ops_Member_1140),
    (6455353, 0.990523, 0.860998) -- Mayerly Murillo (Ops_Member_1140),
    (6458660, 0.976602, 0.747608) -- Ops_Member_1262 (Ops_Member_1140),
    (6458659, 0.994649, 0.867043) -- Ops_Member_1198 (Ops_Member_1140),
    (5303250, 0.990937, 0.716338) -- Karol Parra (Ops_Member_1140),
    (5853902, 0.963120, 0.861217) -- Francisco Lopez (Ops_Member_1213),
    (6024905, 0.982224, 0.875692) -- Leidy Espejo (Ops_Member_1213),
    (6033733, 0.920291, 0.644971) -- Edwar Bernal (Ops_Member_1213),
    (6071218, 0.807663, 0.737050) -- Luis Matute (Ops_Member_1213),
    (6309292, 0.692388, 0.218538) -- Juan Contreras (Ops_Member_1213),
    (6313216, 0.997900, 0.873759) -- Layis Miranda (Ops_Member_1213),
    (6313223, 0.903767, 0.689883) -- Nicolle Castro (Ops_Member_1213),
    (6401320, 0.983605, 0.714002) -- Ops_Member_1267 (Ops_Member_1213),
    (6459671, 0.618946, 0.497006) -- Ops_Member_1255 (Ops_Member_1213),
    (6458225, 0.947853, 0.728857) -- Johhan Mogollon (Ops_Member_1213),
    (6328634, 0.878813, 0.769439) -- Johan Sánchez (Ops_Member_1213),
    (6459670, 0.496537, 0.180892) -- Jonathan Sua (Ops_Member_1213),
    (6453853, 0.947043, 0.864544) -- Lizeth Figueroa (Ops_Member_1213),
    (6458665, 0.936505, 0.789844) -- Camilo Vega (Ops_Member_1213),
    (6459668, 0.987713, 0.848219) -- Maria Torres (Ops_Member_1213),
    (6075729, 0.847530, 0.722869) -- Ops_Member_1226 (Ops_Member_1213),
    (6327102, 0.954044, 0.825739) -- Francy Plazas (Ops_Member_1213),
    (6470133, 0.995519, 0.872717) -- Nicole Segovia (Ops_Member_1213),
    (6466724, 0.906591, 0.599124) -- Heidy Velasco (Ops_Member_1213),
    (5910050, 0.988363, 0.861617) -- Ops_Member_1234 (Ops_Member_1242),
    (6095656, 0.945133, 0.812337) -- Juan Muñoz (Ops_Member_1242),
    (6237495, 0.879685, 0.651750) -- Luis Mejia (Ops_Member_1242),
    (6237599, 0.952520, 0.770932) -- Ops_Member_1279 (Ops_Member_1242),
    (6333401, 0.203396, 0.074714) -- María Sarmiento (Ops_Member_1242),
    (6339710, 0.995841, 0.908422) -- Lily Chaparro (Ops_Member_1242),
    (6339857, 0.952113, 0.854288) -- Ops_Member_1084 (Ops_Member_1242),
    (6392628, 0.755490, 0.683105) -- Miguel Galindo (Ops_Member_1242),
    (6431610, 0.955676, 0.813382) -- Natalia Acosta (Ops_Member_1242),
    (6458189, 0.910876, 0.826256) -- Lizbeth Bernal (Ops_Member_1242),
    (6458229, 0.926830, 0.738524) -- Nicolle Contreras (Ops_Member_1242),
    (6459674, 0.861210, 0.787764) -- Merlinda Freyle (Ops_Member_1242),
    (6458170, 0.886562, 0.730053) -- Luz Duque (Ops_Member_1242),
    (6458128, 0.976980, 0.830491) -- Ops_Member_1184 (Ops_Member_1242),
    (6466744, 0.906118, 0.850606) -- Luisa Caicedo (Ops_Member_1242),
    (6466709, 0.975523, 0.819612) -- Laura Callejas (Ops_Member_1242),
    (6466465, 0.973209, 0.848467) -- Ops_Member_1208 (Ops_Member_1242),
    (4975504, 0.959277, 0.818135) -- Ever Alarcon (Ops_Member_1204),
    (5745933, 0.975789, 0.784331) -- Paula Segura (Ops_Member_1204),
    (6179375, 0.933165, 0.714411) -- Juan Bejarano (Ops_Member_1204),
    (6200892, 0.992544, 0.840016) -- Mariana Quintero (Ops_Member_1204),
    (6458263, 0.985740, 0.864584) -- Jhonatan Ching (Ops_Member_1204),
    (6312878, 0.993939, 0.902279) -- Ops_Member_1268 (Ops_Member_1204),
    (6461065, 0.895886, 0.735185) -- Nicole Lechuga (Ops_Member_1204),
    (6459673, 0.958731, 0.856417) -- Ops_Member_1172 (Ops_Member_1204),
    (6458186, 0.996714, 0.902074) -- Ops_Member_1137 (Ops_Member_1204),
    (6459675, 0.917036, 0.725956) -- Nicolle Castillo (Ops_Member_1204),
    (6459676, 0.871296, 0.590632) -- Samuel Otero (Ops_Member_1204),
    (6455369, 0.861910, 0.671558) -- Leidy Castro (Ops_Member_1204),
    (6458145, 0.913250, 0.716960) -- Juan Brango (Ops_Member_1204),
    (6454088, 0.991846, 0.794931) -- Erik Garzón (Ops_Member_1204),
    (6466723, 0.930308, 0.751149) -- Solange Rios (Ops_Member_1204),
    (6469680, 0.882562, 0.696090) -- Juan Gualdrón (Ops_Member_1204)
) AS T(IdCCMS, ADH_CORREGIDA, ADH_ACIDA);

CREATE CLUSTERED INDEX CIX_ADH_Raw ON #TempADH_Agentes_Raw(IdCCMS);

-- =========================================================================================
-- 5. TABLA TEMPORAL: PROMEDIO DE ADHERENCIA DE TROPA POR SUPERVISOR
-- =========================================================================================
SELECT 
    b.Supervisor,
    CAST(AVG(a.ADH_CORREGIDA) AS DECIMAL(18,4)) AS ADH_VDF_Promedio,
    CAST(AVG(a.ADH_ACIDA) AS DECIMAL(18,4)) AS ADH_Acido_Promedio
INTO #TempADH_Supervisor
FROM #TempADH_Agentes_Raw a
INNER JOIN #TempHeadCount_Agentes b ON a.IdCCMS = b.IdCCMS
GROUP BY b.Supervisor;

CREATE CLUSTERED INDEX CIX_ADH_Sup ON #TempADH_Supervisor(Supervisor);

-- =========================================================================================
-- 6. EXTRACCION DE LLAMADAS Y AHT (Consolidado por equipo del Supervisor)
-- =========================================================================================
SELECT
    C.Supervisor,
    SUM(a.contestadas) AS TotalContestadas,
    SUM(a.AHT * a.contestadas) AS TotalHablando 
INTO #TempLlamadas_Sup
FROM [WFM CMS].[dbo].[tbGenesysLlamadasAgenteCola30Min] a WITH(NOLOCK)
INNER JOIN #TempHeadCount_Agentes b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(a.Agente))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(a.Agente))) 
    END
) = b.Usuario
INNER JOIN #TempCoordinadores_ID C ON b.Supervisor = C.Supervisor
WHERE a.Fecha >= @BeginPeriod AND a.Fecha < @NextDayAfterEnd
  AND REPLACE(a.Cola, 'VQ_', '') IN ('CBU_NLM_Mass_General_2_THub')
GROUP BY C.Supervisor;

CREATE CLUSTERED INDEX CIX_Llam ON #TempLlamadas_Sup(Supervisor);

-- =========================================================================================
-- 7. EXTRACCION DE TRANSFERENCIAS (Consolidado por equipo del Supervisor)
-- =========================================================================================
SELECT
    C.Supervisor,
    COUNT(*) * 1.0 AS TotalTransferidas
INTO #TempTransferidas_Sup
FROM [Kestrel Telecom].[dbo].[tbTelco_ClientTransferenciaBajas] a WITH(NOLOCK)
INNER JOIN #TempHeadCount_Agentes b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(a.LoginOrigen))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(a.LoginOrigen))) 
    END
) = b.Usuario
INNER JOIN #TempCoordinadores_ID C ON b.Supervisor = C.Supervisor
WHERE a.InicioLlamada >= @BeginPeriod AND a.InicioLlamada < @NextDayAfterEnd
  AND a.ColaOrigen IN ('CBU_NLM_Mass_General_2_THub')
GROUP BY C.Supervisor;

CREATE CLUSTERED INDEX CIX_Trans ON #TempTransferidas_Sup(Supervisor);

-- =========================================================================================
-- 8. EXTRACCION DE FCR (Consolidado por equipo del Supervisor)
-- =========================================================================================
SELECT
    C.Supervisor,
    CAST((1.0 - SUM(CASE WHEN a.Cola IN ('CBU_NLM_Mass_General_2_THub') THEN a.Rellviidmulti ELSE 0 END) * 1.0 / 
         NULLIF(SUM(CASE WHEN a.Cola IN ('CBU_NLM_Mass_General_2_THub') THEN a.Llamadasmulti ELSE 0 END), 0)) AS DECIMAL(18,4)) AS FCR_General
INTO #TempFCR_Sup
FROM [Kestrel Telecom].[dbo].[tbMultichannelIntegrado] a WITH(NOLOCK)
INNER JOIN #TempHeadCount_Agentes b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(a.Agente))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(a.Agente))) 
    END
) = b.Usuario
INNER JOIN #TempCoordinadores_ID C ON b.Supervisor = C.Supervisor
WHERE a.Creationdate >= @BeginPeriod AND a.Creationdate < @NextDayAfterEnd
GROUP BY C.Supervisor;

CREATE CLUSTERED INDEX CIX_FCR ON #TempFCR_Sup(Supervisor);

-- =========================================================================================
-- 9. EXTRACCION DE DELTA (Consolidado por equipo del Supervisor - SFID DTUAT703)
-- =========================================================================================
SELECT 
    C.Supervisor,
    CAST(AVG(TRY_CONVERT(FLOAT, a.DELTA)) AS DECIMAL(18,4)) AS Delta_Obtenido
INTO #TempDelta_Sup
FROM [Kestrel Telecom].[dbo].[tbMovimientosOTColor] a WITH(NOLOCK)
INNER JOIN #TempHeadCount_Agentes b ON (
    CASE 
        WHEN LOWER(LTRIM(RTRIM(a.NUM_OT_PADRE_LOGIN))) IN ('nherre12', 'nherre13') THEN 'nherre14' 
        ELSE LOWER(LTRIM(RTRIM(a.NUM_OT_PADRE_LOGIN))) 
    END
) = b.Usuario
INNER JOIN #TempCoordinadores_ID C ON b.Supervisor = C.Supervisor
WHERE a.NUM_OT_PADRE_FI >= @BeginPeriod AND a.NUM_OT_PADRE_FI < @NextDayAfterEnd
  AND a.SFID LIKE '%DTUAT703%'
GROUP BY C.Supervisor;

CREATE CLUSTERED INDEX CIX_Delta ON #TempDelta_Sup(Supervisor);

-- =========================================================================================
-- 10. FUSION FINAL DE METRICAS DEL SUPERVISOR
-- =========================================================================================
SELECT 
    C.Supervisor,
    C.IdCCMS_Coord,
    ISNULL(ll.TotalContestadas, 0) AS Llamadas_Sumadas,
    ISNULL(fcr.FCR_General, 0) AS FCR_Promedio,
    CASE 
        WHEN ISNULL(ll.TotalContestadas, 0) = 0 THEN 0 
        ELSE CAST(ISNULL(tr.TotalTransferidas, 0) * 1.0 / ll.TotalContestadas AS DECIMAL(18,4)) 
    END AS TX_Promedio,
    CAST((ll.TotalHablando * 1.0 / NULLIF(ll.TotalContestadas, 0)) AS DECIMAL(18,4)) AS AHT_Promedio, 
    ISNULL(dlt.Delta_Obtenido, 0) AS Delta_Promedio,
    ISNULL(man.ABS_Acido, 0) AS ABS_Acido,
    ISNULL(man.B2P_Obtenido, 0) AS B2P_Obtenido,
    ISNULL(adh.ADH_VDF_Promedio, 0) AS ADH_VDF_Promedio,
    ISNULL(adh.ADH_Acido_Promedio, 0) AS ADH_Acido_Promedio
INTO #TempConsolidado_Final
FROM #TempCoordinadores_ID C
LEFT JOIN #TempLlamadas_Sup ll ON C.Supervisor = ll.Supervisor
LEFT JOIN #TempTransferidas_Sup tr ON C.Supervisor = tr.Supervisor
LEFT JOIN #TempFCR_Sup fcr ON C.Supervisor = fcr.Supervisor
LEFT JOIN #TempDelta_Sup dlt ON C.Supervisor = dlt.Supervisor
LEFT JOIN #TempManual_Metrics man ON C.Supervisor = man.Supervisor
LEFT JOIN #TempADH_Supervisor adh ON C.Supervisor = adh.Supervisor;

CREATE CLUSTERED INDEX CIX_Cons ON #TempConsolidado_Final(Supervisor);

-- =========================================================================================
-- 11. DESPIVOTE FINAL (NIVEL SUPERVISOR - LOB: MASS UNIT_A 2)
-- =========================================================================================
SELECT 
    @BeginPeriod AS BeginPeriod,
    @EndPeriod AS EndPeriod,
    'NovaCore BPO' AS Country,
    'OffShore' AS Market,
    'Kestrel Telecom' AS Client,
    'MASS UNIT_A 2' AS LobName,
    F.Supervisor AS SUPERVISOR,
    CAST(F.IdCCMS_Coord AS BIGINT) AS IdCCMS,
    Unpivoted.KpiName,
    Unpivoted.Score
FROM #TempConsolidado_Final F
CROSS APPLY (
    VALUES 
        ('Llamadas Contestadas_VDF', CAST(F.Llamadas_Sumadas AS DECIMAL(18,4))),
        ('FCR_VDF',                  CAST(F.FCR_Promedio AS DECIMAL(18,4))),
        ('FCR7D_VDF',                CAST(F.FCR_Promedio AS DECIMAL(18,4))),  -- Se clona el valor de FCR_VDF
        ('TX_VDF',                   CAST(F.TX_Promedio AS DECIMAL(18,4))),
        ('AHT_VDF',                  CAST(F.AHT_Promedio AS DECIMAL(18,4))), 
        ('B2P_VDF',                  CAST(F.B2P_Obtenido AS DECIMAL(18,4))),
        ('% ABS _Acido_VDF',         CAST(F.ABS_Acido AS DECIMAL(18,4))),
        ('Delta_VDF',                CAST(F.Delta_Promedio AS DECIMAL(18,4))),
        ('ADH_VDF',                  CAST(F.ADH_VDF_Promedio AS DECIMAL(18,4))),
        ('% ADH__Acido_VDF',         CAST(F.ADH_Acido_Promedio AS DECIMAL(18,4)))
) AS Unpivoted(KpiName, Score)
WHERE Unpivoted.Score IS NOT NULL
ORDER BY F.IdCCMS_Coord, Unpivoted.KpiName;
