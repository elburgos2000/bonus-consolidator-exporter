USE Kestrel Telecom;
SET NOCOUNT ON;
SET DATEFORMAT ymd;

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
      OR IdCCMS IN (5177528, 6076081, 6233700, 5901233, 6027362)
      OR Usuario IN ('jcalde86', 'jsanc455', 'jfern366', 'gdelga19', 'mbeltr20')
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
(6108415, 0.3183), (6306531, 0.4605), (6308940, 0.2081), (6404867, 0.4594),
        (6088854, 0.0473), (6465439, 0.1366), (6465680, 0.0491), (6465374, 0.1170),
        (6475951, 0.8536), (6468429, 0.1771), (6465612, 0.1735), (6465365, 0.2095),
        (6465508, 0.2743), (6332104, 0.3034), (6466608, 0.1856), (6465404, 0.1933),
        (6167236, 0.4024), (1374986, 1.0000), (2262348, 0.0672), (2280246, 0.0927),
        (4935910, 0.0961), (5017448, 0.0643), (5226527, 0.0349), (6054629, 0.3116),
        (6108417, 0.2346), (6141481, 0.0445), (4648749, 0.0756), (4868011, 0.1898),
        (4985987, 0.0940), (5794092, 0.3496), (5922383, 0.3583), (6057935, 0.0949),
        (6064967, 0.3148), (6099937, 0.0859), (6278583, 0.2761), (4354185, 0.8491),
        (5732793, 0.1153), (5870344, 0.1021), (5966278, 0.2327), (6027365, 0.0125),
        (6186011, 0.2451), (6330724, 0.1462), (6392563, 0.1715), (6392709, 0.1510),
        (6394121, 0.0287), (6401239, 0.1044), (6404883, 0.1360), (6427531, 0.1097),
        (6423391, 0.2141), (5942788, 0.3077), (6004560, 0.3017), (6059783, 0.2631),
        (6313297, 0.0465), (6332095, 0.1483), (6355068, 0.1779), (6359148, 0.3759),
        (6392637, 0.3091), (6399878, 0.0530), (6404884, 0.1174), (6429122, 0.1373),
        (6427530, 0.1022), (5299235, 0.0547), (5800697, 1.0000), (5853901, 0.1565),
        (5901019, 0.2814), (5910078, 0.2122), (5966452, 0.0513), (5967728, 0.1316),
        (6031047, 0.1633), (6076089, 0.0510), (6105314, 0.0781), (6149664, 0.0773),
        (6200809, 0.1009), (6203619, 0.1795), (6215663, 0.0441), (6218123, 0.1362),
        (6218125, 0.1916), (6236417, 0.1288), (6236869, 0.0563), (6237641, 0.1833),
        (6248367, 0.0425), (6308595, 0.1023), (6328694, 0.1429), (6330550, 0.0894),
        (6355075, 0.2121), (6355107, 0.1542), (6359077, 0.0980), (6424149, 0.4118),
        (1973731, 0.8157), (4869554, 0.1842), (5029155, 0.0644), (5561945, 0.2808),
        (5561974, 0.0798), (5745948, 0.2355), (5923599, 0.1948), (6006131, 0.0678),
        (6012956, 0.1158), (6033767, 0.1952), (6042882, 0.0828), (6043366, 0.1049),
        (6057876, 0.0333), (6427529, 0.0326), (5347470, 0.0839), (5812190, 0.2690),
        (5901023, 0.1418), (5901025, 0.4790), (6024867, 0.1675), (6028235, 0.0139),
        (6244374, 0.3483), (6253101, 0.0911), (6314370, 0.2578), (6315294, 0.0663),
        (6355063, 0.1116), (6429109, 0.0627), (6434721, 0.2207), (6427523, 1.0000),
        (6423412, 0.0804), (692116, 0.1153), (2768292, 0.0358), (2792537, 0.1648),
        (3135893, 0.0785), (3255923, 0.1660), (4827343, 1.0000), (4931409, 0.5696),
        (4997468, 0.0795), (5027848, 0.0413), (5339053, 0.1594), (5689028, 0.1399),
        (5854884, 0.2601), (5870341, 0.0224), (5939097, 0.2484), (5966382, 0.0197),
        (6012713, 0.0311), (6014121, 0.1120), (6040263, 0.9766), (6187285, 0.1427),
        (6203670, 0.0833), (5811085, 0.2293), (5812198, 0.2095), (5861699, 0.1906),
        (5872103, 0.0852), (5901036, 0.1063), (5901235, 0.1139), (5945500, 0.1347),
        (5966307, 0.1315), (5966451, 0.1443), (6013030, 0.1607), (6036497, 0.0549),
        (6043011, 0.0635), (6045212, 0.0442), (6076041, 0.3468), (6076090, 0.0562),
        (6149741, 0.0212), (6313230, 0.9468), (6355061, 0.0767), (6394117, 0.1843),
        (6404882, 0.0723), (6432055, 0.1667), (5785430, 0.0287), (5756663, 0.2197),
        (5803470, 0.2554), (5853908, 0.2452), (5853910, 0.0956), (5959033, 0.2926),
        (5966295, 0.1077), (6024925, 0.0838), (6033801, 0.2816), (6043367, 0.9745),
        (6075763, 0.4365), (6169457, 0.2764), (6315940, 0.0263), (6332124, 0.2503),
        (6392627, 0.1292), (6392645, 0.3600), (6392676, 0.2018), (6392686, 0.4938),
        (6393905, 0.2715), (6397223, 0.1293), (6397478, 0.0683), (6401315, 0.0613),
        (6401317, 0.1410), (6404880, 0.2353), (6431568, 0.0886), (6431556, 1.0000),
        (6067872, 0.7851), (6431571, 0.0963), (6431573, 0.0771), (6431612, 0.1235),
        (6431570, 0.3693), (6465367, 0.1973), (1676659, 0.0606), (1805911, 0.1568),
        (2366405, 0.0335), (4615984, 0.0893), (4805687, 0.0741), (4898312, 0.0199),
        (5178416, 0.0216), (5305688, 0.0642), (5651716, 0.0366), (5748387, 0.2660),
        (5804746, 0.0466), (5852245, 0.1626), (5959034, 0.1801), (6024935, 0.0041),
        (6042267, 0.0387), (6105339, 0.2293), (6105347, 0.0559), (6220123, 0.1940),
        (6236090, 0.1123), (6392650, 0.4018), (5778529, 0.3497), (5855140, 0.2194),
        (5901051, 0.1008), (5945485, 0.1221), (5945486, 0.1167), (5967682, 0.1729),
        (5967693, 0.0660), (6033757, 0.1693), (6038962, 0.0860), (6045005, 0.0396),
        (6045058, 0.0724), (6062743, 0.1527), (6105376, 0.0847), (6201538, 0.2058),
        (6218130, 0.0859), (4578119, 0.2323), (5851084, 0.1910), (5860273, 0.1426),
        (5902708, 0.2266), (5918238, 0.2679), (5945419, 0.0890), (5967719, 0.0548),
        (5969059, 0.0859), (5971408, 0.0532), (5971424, 0.0865), (6014135, 0.0780),
        (6077815, 0.1646), (6105352, 0.0782), (6184544, 0.1865), (6201659, 0.1558),
        (6201780, 0.1391), (6331825, 0.3283), (6363398, 0.4776), (6390985, 0.1827),
        (6401288, 0.1575), (6404881, 0.1139), (6308978, 0.0586), (4819748, 0.1003),
        (5089636, 0.2378), (5962471, 0.1537), (6043321, 0.9722), (6045152, 0.7754),
        (6148624, 0.3353), (6154817, 0.7230), (6201679, 0.3647), (6215709, 0.2627),
        (6238322, 0.3047), (6355056, 0.2203), (6356753, 0.0918), (6357866, 0.6918),
        (6359048, 0.1050), (6359124, 0.0347), (6359150, 0.5520), (6392688, 0.0461),
        (6398448, 0.0323), (6398730, 0.1115), (6404865, 0.1017), (5327757, 0.2424),
        (6018902, 0.1109), (6423364, 0.0794), (6430417, 0.2058), (6430420, 0.0328),
        (6430419, 0.0732), (6430436, 0.1574), (6430437, 0.0602), (6430406, 0.0267),
        (6423365, 0.1337), (6423368, 0.1139), (6423371, 0.2574), (6423366, 0.0736),
        (6427520, 0.0585), (6423367, 0.1102), (6431591, 0.0947), (6465565, 0.7352),
        (6466679, 0.1966), (748952, 0.0422), (5225229, 0.1291), (5748454, 0.5223),
        (5794085, 0.1872), (6040249, 0.4143), (6043323, 0.7433), (6045147, 0.1966),
        (6062790, 0.0000), (6077846, 0.0791), (6143766, 0.0430), (6184543, 0.0170),
        (6200900, 0.1579), (6253102, 0.2052), (6294149, 0.0808), (6323503, 0.1328),
        (6390222, 0.1065), (6392644, 0.4938), (6392715, 0.1114), (6394132, 0.1160),
        (6396979, 0.0845), (6397437, 0.1904), (6404869, 0.3277), (6404870, 0.0679),
        (6392723, 0.0959), (6470114, 0.0948), (6466442, 0.1784), (6466609, 0.3432),
        (6466444, 0.3987), (6220170, 0.2445), (5812175, 0.0884), (5862737, 0.0768),
        (6028292, 0.3735), (6392636, 0.0415), (6392683, 0.1668), (6396909, 0.1132),
        (6397431, 0.2635), (6404886, 0.6737), (5808992, 0.9853), (5303247, 0.1928),
        (5709239, 0.1770), (4824001, 0.1149), (4823601, 0.1531), (5045772, 0.1995),
        (4999140, 0.1397), (5709511, 0.2713), (4824017, 0.1419), (6086114, 0.0514),
        (4825411, 0.9766), (5605633, 0.4699), (6086121, 0.1389), (5039712, 0.2697),
        (6086107, 0.1191), (6465620, 0.2686), (6466674, 0.2101), (6466600, 0.0708),
        (6218618, 0.0745), (6135918, 0.1539), (6233702, 0.0826), (6244209, 0.0428),
        (6234805, 0.0511), (6085819, 1.0000), (4999167, 0.0537), (5605433, 0.0656),
        (6085825, 0.4035), (5606127, 0.1388), (4620336, 0.1490), (6236126, 0.1373),
        (6466634, 0.2449), (6251785, 0.2791), (5944113, 0.1584), (6465871, 0.2641),
        (6466683, 0.1420), (6465368, 0.2242), (6470118, 0.1094), (6466590, 0.0778),
        (6465616, 0.2444), (6465631, 0.0764), (6465393, 0.1614), (6465570, 0.0820),
        (6030990, 0.1333), (6466474, 0.1751), (5332120, 0.1673), (5446797, 0.1042),
        (5665004, 0.1157), (5812159, 0.2735), (5814519, 0.5391), (5926274, 0.2213),
        (5989769, 0.1158), (6024907, 0.6272), (6062801, 0.0725), (6062974, 0.0600),
        (6067890, 0.1411), (6076081, 0.1825), (6221844, 0.2418), (6233700, 0.1257),
        (4919692, 0.0609), (5901233, 0.2345), (5942812, 0.1427), (5948189, 0.1007),
        (5966242, 0.2930), (5989027, 0.2021), (5989041, 0.1261), (6009907, 0.1725),
        (6027362, 0.2467), (6028261, 0.2482), (6038972, 0.0815), (6062754, 0.0221),
        (6062834, 0.1742), (6201667, 0.3194), (3974163, 0.4381), (5812197, 0.0820),
        (6027360, 0.1179), (6038970, 0.1463), (6063100, 0.0930), (6189203, 0.0991),
        (6199448, 0.0588), (6200884, 0.6435), (6237606, 0.1121), (6313228, 0.1172),
        (6390192, 0.0846), (6392632, 0.1943), (6401314, 0.0513), (6401316, 0.0942),
        (6432051, 0.0385), (4979313, 0.1005), (3616211, 0.1975), (5638255, 0.1735),
        (5966337, 0.0765), (5989055, 0.2140), (6105357, 0.2397), (6105406, 0.2103),
        (6185720, 0.1376), (6200895, 0.0884), (6215675, 0.0656), (6302315, 0.4020),
        (6314526, 0.1318), (6327130, 0.1420), (6359049, 0.3477), (6458237, 0.1812),
        (6455367, 0.2419), (5011009, 0.0881), (5557442, 0.0708), (5971532, 0.2924),
        (6357869, 1.0000), (6358966, 0.1924), (6404887, 0.4220), (6450721, 0.0186),
        (6450714, 0.0521), (6450716, 0.0747), (6267715, 0.3279), (6450718, 0.2649),
        (6404905, 0.1956), (6449278, 0.0702), (4965811, 0.0957), (6458129, 0.1134),
        (6314529, 0.5991), (6466710, 0.1619), (6466716, 0.1119), (5910359, 0.3987),
        (6033780, 0.0663), (6219026, 0.0835), (6357872, 0.1451), (6359073, 0.0369),
        (6359122, 0.0963), (6359146, 0.0851), (6359167, 0.1182), (6359168, 0.0559),
        (6392630, 0.5503), (6392638, 0.0607), (6398472, 0.2134), (6404866, 0.0920),
        (6458152, 0.3245), (6458734, 0.1066), (6458151, 0.0573), (6454092, 0.0934),
        (6454093, 0.4485), (6290624, 0.2500), (5944144, 0.2098), (5972237, 0.9375),
        (6066439, 0.1895), (6184391, 0.0134), (6184540, 0.3694), (6199485, 0.2575),
        (6387503, 0.0552), (6392678, 0.0575), (6397184, 0.0858), (6401236, 0.1955),
        (6404878, 0.0534), (6458748, 0.0322), (6453856, 0.0883), (6458190, 0.0693),
        (6455365, 0.1838), (6454080, 0.1921), (6454089, 0.3729), (6466733, 0.1029),
        (5665029, 0.2294), (5867400, 0.1804), (5989040, 0.0000), (5997998, 0.1430),
        (6012599, 0.1060), (6040203, 0.1675), (6237604, 0.4012), (6237636, 0.6036),
        (6299773, 0.2109), (6308939, 0.0864), (6357789, 0.3955), (6401312, 0.1545),
        (6404879, 0.0414), (6434722, 0.3321), (6423384, 0.1964), (6431834, 0.0865),
        (6431590, 0.2383), (6431569, 0.1232), (6466466, 0.1845), (5353005, 0.4087),
        (5861702, 0.2803), (6213576, 0.3770), (6313231, 0.1003), (6404875, 0.3042),
        (6459669, 0.0355), (6450717, 0.0454), (6449274, 0.2882), (6449267, 0.0396),
        (6450336, 0.0652), (6449286, 0.0311), (6458150, 0.1117), (6454094, 0.0428),
        (6458126, 0.1452), (6454090, 0.1739), (6457114, 0.0495), (6466729, 0.0200),
        (6467490, 0.2428), (5852481, 0.1829), (5901033, 0.0344), (6045149, 0.0851),
        (6045155, 0.2313), (6054636, 0.2680), (6200902, 0.1519), (6278966, 0.1887),
        (6392692, 0.0699), (6394123, 0.0699), (6396999, 0.1532), (6397435, 0.1053),
        (6458271, 0.3648), (6458658, 0.0199), (6455353, 0.0305), (6458660, 0.0923),
        (6458659, 0.0508), (5303250, 0.1504), (5853902, 0.0933), (6024905, 0.0840),
        (6033733, 0.3174), (6071218, 0.1112), (6309292, 0.5322), (6313216, 0.0562),
        (6313223, 0.2460), (6401320, 0.1902), (6459671, 0.4554), (6458225, 0.2710),
        (6328634, 0.0957), (6459670, 0.9214), (6453853, 0.0673), (6458665, 0.0572),
        (6459668, 0.0946), (6075729, 0.3018), (6327102, 0.0655), (6470133, 0.0509),
        (6466724, 0.3355), (5910050, 0.0758), (6095656, 0.1595), (6237495, 0.3256),
        (6237599, 0.2387), (6333401, 0.7340), (6339710, 0.0243), (6339857, 0.0813),
        (6392628, 0.4371), (6431610, 0.0493), (6458189, 0.2075), (6458229, 0.3236),
        (6459674, 0.1901), (6458170, 0.1949), (6458128, 0.0752), (6466744, 0.0788),
        (6466709, 0.1435), (6466465, 0.0863), (4975504, 0.0999), (5745933, 0.1049),
        (6179375, 0.1860), (6200892, 0.0660), (6458263, 0.0823), (6312878, 0.1168),
        (6461065, 0.1778), (6459673, 0.1013), (6458186, 0.0510), (6459675, 0.1995),
        (6459676, 0.2818), (6455369, 0.2504), (6458145, 0.1802), (6454088, 0.1009),
        (6466723, 0.1796), (6469680, 0.3273), (6392257, 0.0139), (5885834, 0.0261),
        (6144601, 0.0045), (5854916, 0.0179), (6325744, 0.0252), (5849232, 0.0086),
        (6069391, 0.0137), (6380618, 0.0075), (5974166, 0.0141), (6499322, 0.0050),
        (6502328, 0.0078), (6499290, 0.0000), (6365426, 0.0367), (6168564, 0.0001)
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
(6465374, 'alope348', 0.4667), (6465404, 'bwattgo', 0.0000), (6465680, 'dhuertad', 0.6250),
        (6306531, 'hamayac1', 0.1111), (6465439, 'javilag9', 0.2667), (6308940, 'jmart575', 0.1000),
        (6475951, 'jmart587', 0.3333), (6404867, 'jrodr584', 0.2917), (6332104, 'jsalamat', 0.1250),
        (6167236, 'llimabe', 0.2222), (6468429, 'lmart313', 0.2500), (6088854, 'mbermeo2', 0.1304),
        (6465365, 'mortizmj', 0.2500), (6108415, 'sbermudz', 0.2222), (6465612, 'tmoscos', 0.3000),
        (6465508, 'lrami183', 0.1429), (6466608, 'ctorr147', 0.0000), (6394118, 'sgonz277', 1.0000),
        (6069391, 'bnavarrj', 0.0000), (6325744, 'cvarg100', 0.1667), (6144601, 'gguayam1', 0.0476),
        (6365426, 'jlazoac1', 0.1250), (5974166, 'kliendo1', 0.0000), (5854916, 'mhuert20', 0.3750),
        (6380618, 'mpachas2', 0.1250), (5849232, 'nhuanch3', 0.2000), (6168564, 'nnolevi', 0.0000),
        (6499290, 'vcastr22', 0.0000), (5885834, 'eayalag5', 0.0909), (6502328, 'dalbang4', 0.0000),
        (6392257, 'nrosill4', 0.0000), (6499322, 'laguil34', 0.0000), (6027365, 'acubide4', 0.1200),
        (6401239, 'agraci21', 0.1818), (6392709, 'amateus7', 0.0833), (4354185, 'arinco20', 0.1667),
        (5966278, 'bcamach6', 0.0000), (5732793, 'cgilfiq', 0.0000), (6404883, 'dpittae', 0.0909),
        (6427531, 'gayalac5', 0.0000), (5870344, 'jacost57', 0.1000), (6392563, 'mgonz489', 0.1000),
        (6394126, 'mmart552', 0.0769), (6423391, 'sgarc332', 0.0000), (6330724, 'smezame2', 0.0909),
        (6394121, 'tlopezf4', 0.2727), (6186011, 'vfern152', 0.1000), (6427530, 'corjuelg', 0.0476),
        (6004560, 'crodr288', 0.1795), (6355068, 'dballen3', 0.0800), (6424559, 'dninore', 0.0000),
        (6059783, 'dsantac4', 0.1818), (6332120, 'hcastilg', 0.0000), (6399878, 'jrodr585', 0.1000),
        (6429122, 'kbernal9', 0.1000), (6313297, 'nmoren68', 0.0132), (6359148, 'pespinou', 0.0385),
        (6404884, 'rinfantc', 0.0357), (6392637, 'sportel', 0.0000), (6332095, 'ycontreg', 0.0676),
        (5942788, 'dgutie98', 0.3929), (6218123, 'cpriet32', 0.0667), (5910078, 'dlisdia', 0.0000),
        (6329138, 'dsanc276', 0.0000), (6040264, 'efierro3', 0.1000), (6248367, 'epinero3', 0.1538),
        (6218125, 'jalvear5', 0.1667), (6237641, 'jcabez16', 0.0000), (5299235, 'jguer149', 0.0714),
        (6031047, 'jmonto43', 0.2500), (6328694, 'jortiz12', 0.4000), (6359077, 'jruizcr', 0.2857),
        (6236869, 'jsanta23', 0.2500), (6105314, 'kmalago3', 0.2381), (6215663, 'lespin64', 0.0833),
        (6203619, 'llopez75', 0.2667), (6330550, 'lotalva4', 0.1429), (6355107, 'nmarinb1', 0.1111),
        (6236417, 'pandrea', 0.0556), (5967728, 'rsangam3', 0.0000), (6200809, 'scarde26', 0.0833),
        (6308595, 'srodr279', 0.2500), (5966452, 'srojasg4', 0.1304), (6076089, 'svanegac', 0.2000),
        (6355075, 'vcarcam1', 0.4737), (5176491, 'walvare3', 0.1538), (5853901, 'wperezc6', 0.0625),
        (5901019, 'yperezr9', 0.2222), (4955264, 'dmontanf', 0.1000), (6424149, 'yperezf3', 0.0909),
        (6149664, 'jdavidp3', 0.0000), (5800697, 'tramirek', 0.0000), (6315294, 'abarboz3', 0.1429),
        (5347470, 'crami181', 0.1250), (6429109, 'emontesx', 0.2381), (6024867, 'hmoncad', 0.0000),
        (6244374, 'jrive185', 0.0000), (6423412, 'jrojasn5', 0.1250), (5812190, 'kponton', 0.2222),
        (5901023, 'lalfonsq', 0.1250), (5901025, 'mcarrenj', 0.1333), (6028235, 'ocampom1', 0.1132),
        (6434721, 'scasall3', 0.1875), (6314370, 'venciso1', 0.1818), (6253101, 'ymeloca', 0.1282),
        (6355063, 'csanc250', 0.0000), (5029155, 'blesmes', 0.0000), (5561945, 'csilvab2', 0.0000),
        (6427529, 'dmart281', 0.0000), (4869554, 'drodr308', 0.1000), (6033767, 'jcifue15', 0.1818),
        (6042882, 'jpizapi', 0.1000), (6186012, 'karaujo4', 0.2857), (6057876, 'knunezv', 0.2727),
        (5561974, 'mleivar1', 0.0588), (5923599, 'mtorope', 0.0000), (5745948, 'nalons27', 0.3333),
        (6043366, 'ygonz160', 0.2308), (6006131, 'jgarzo72', 0.3333), (6012956, 'jmoncadc', 0.0000),
        (5966307, 'ahurta18', 0.1111), (6432055, 'cbustamo', 0.1905), (5665290, 'cvelasqq', 0.0909),
        (6394117, 'javilam9', 0.1538), (5901036, 'jcasare3', 0.0270), (6043011, 'jdacost4', 0.0833),
        (6036497, 'jfern359', 0.1515), (6013030, 'jgome244', 0.1111), (5901235, 'jhurta46', 0.1000),
        (6045212, 'jrome223', 0.1034), (6149741, 'jtiquec', 0.0526), (5811085, 'lbarber5', 0.1852),
        (5945500, 'lbonillo', 0.1458), (5872103, 'lvilori1', 0.0357), (5861699, 'marisme2', 0.0526),
        (6404882, 'mbarragn', 0.1538), (6076090, 'mblan138', 0.0556), (5812198, 'mforeroq', 0.0526),
        (6355061, 'mrodr574', 0.1538), (5966451, 'smore154', 0.0625), (6076041, 'ycastr18', 0.0909),
        (6313230, 'yobando8', 0.2727), (5785430, 'nmolinau', 0.1250), (5782570, 'mmosquev', 0.2500),
        (6315940, 'abeltr44', 0.1250), (6332124, 'arodr547', 0.0000), (6431571, 'cburgoss', 0.0222),
        (5959033, 'cmoraro5', 0.0833), (6392627, 'csanc251', 0.2400), (5756663, 'dcuervo4', 0.0000),
        (6169457, 'erome131', 0.1429), (6431573, 'fcruzhe', 0.0909), (6393905, 'fmende20', 0.3333),
        (6033801, 'frodr185', 0.4286), (6465367, 'jherr205', 0.1000), (6397478, 'jobandoh', 0.0909),
        (6431775, 'jsalamar', 0.2500), (5803470, 'jtorr226', 0.0833), (5853910, 'kdelgadi', 0.1429),
        (5966295, 'kruizro', 0.0588), (6392645, 'lforerom', 0.1500), (5853908, 'lherr107', 0.2381),
        (6075763, 'lsaboga7', 0.1304), (6431568, 'macevedz', 0.1000), (6024925, 'mcubilld', 0.0597),
        (6199460, 'mpined20', 0.0000), (6404880, 'mpinzonh', 0.1667), (6431612, 'mpinzoni', 0.0000),
        (6392676, 'mpolola', 0.2308), (6401317, 'sfonsecg', 0.1000), (5325615, 'smarcha4', 0.1429),
        (5782582, 'smonte11', 0.2500), (6431570, 'srodr285', 0.1818), (6401315, 'svalerog', 0.0769),
        (6397223, 'jpinil25', 0.1765), (6392686, 'agalindv', 0.0000), (6067872, 'jbarons1', 0.1667),
        (6043367, 'mherr170', 0.0000), (3271025, 'mcadenaf', 0.0000), (5959034, 'arodr512', 0.0625),
        (5804746, 'asaboga2', 0.0000), (6105339, 'fduqueb1', 0.1667), (5852245, 'grodr164', 0.1667),
        (6236090, 'iramir28', 0.2353), (6042267, 'jlealhe1', 0.0000), (6392650, 'jpalac89', 0.2308),
        (6105347, 'jtangar7', 0.1500), (5305688, 'kbaldov', 0.1923), (6220123, 'knaranj4', 0.1667),
        (4898312, 'larmasm1', 0.1250), (5178416, 'lfranc15', 0.0000), (2366405, 'lortizh', 0.2778),
        (6024935, 'lpradar', 0.1818), (4805687, 'mcesped6', 0.1429), (1676659, 'nbautis3', 0.1538),
        (5651716, 'vpiamba', 0.0000), (4615984, 'wgonzalm', 0.3125), (5748387, 'yduquee', 0.1000),
        (1805911, 'mcabre29', 0.2000), (5945419, 'abarre56', 0.0227), (5971424, 'asequea', 0.0800),
        (6390985, 'ccontr26', 0.2143), (5969059, 'cmart287', 0.1944), (6401288, 'crubian9', 0.1111),
        (6184544, 'dloaiza9', 0.2000), (5967719, 'dvalderb', 0.1714), (4578119, 'icamelo', 0.0345),
        (5665003, 'jcacer22', 0.3077), (5851084, 'jgarc664', 0.1250), (5902708, 'jmejiap', 0.0952),
        (6105352, 'jvilori4', 0.1667), (6043375, 'kgonza67', 0.0667), (5918238, 'lrome129', 0.1944),
        (6308978, 'mgonz492', 0.1667), (6014135, 'mrodr577', 0.0455), (6331825, 'myepesm', 0.1667),
        (6363398, 'natehor1', 0.1176), (5860273, 'pcardeno', 0.2308), (5971408, 'sagudelc', 0.0690),
        (6201659, 'smahech1', 0.0714), (6201780, 'yachury3', 0.0000), (6077815, 'ygomezh1', 0.1765),
        (6404881, 'ynaranj5', 0.1579), (6045005, 'aleonce', 0.1053), (6045058, 'barcila', 0.2000),
        (6033757, 'cparrac3', 0.0625), (6105376, 'esilver4', 0.0755), (6218130, 'hferna26', 0.1972),
        (5945485, 'igarc204', 0.1053), (5967682, 'igonz177', 0.2083), (5901051, 'jlozan85', 0.0656),
        (5855140, 'jnumpaq1', 0.2200), (6038962, 'kmurcia4', 0.1600), (5967693, 'lmende26', 0.0889),
        (5778529, 'lrodr286', 0.1000), (6062743, 'mculmar', 0.1739), (5945486, 'mquevedk', 0.0545),
        (6201538, 'tpineda3', 0.1714), (3255923, 'aizqui16', 0.0968), (692116, 'arami141', 0.0667),
        (6014121, 'bvargasm', 0.1250), (3135893, 'dcuella7', 0.0476), (5966382, 'dleurov', 0.0000),
        (5339053, 'drami112', 0.1333), (2768292, 'fpuerto1', 0.1500), (6203670, 'hmunozb', 0.1923),
        (5689028, 'jaragonw', 0.0625), (4997468, 'jgarcesf', 0.0714), (6187285, 'jgonz481', 0.1000),
        (2792537, 'lmorilld', 0.0000), (5870341, 'mcapera4', 0.1333), (5854884, 'mcifuenz', 0.1333),
        (5939097, 'mesquivf', 0.3529), (6012713, 'mtruji12', 0.0833), (6030990, 'aperezjp', 0.0455),
        (6466474, 'dmoral77', 0.0000), (6251785, 'dmore165', 0.2692), (6465570, 'drojasch', 0.2000),
        (6465368, 'javilad1', 0.1667), (6236126, 'jhern288', 0.0556), (5944113, 'jsalcedr', 0.2857),
        (6466634, 'kduenas4', 0.1667), (6465393, 'lpadillc', 0.0000), (6465631, 'pcorreda', 0.1333),
        (6470118, 'sbalvue', 0.0667), (4620336, 'sfariasb', 0.0000), (6466683, 'stovard2', 0.3333),
        (6466590, 'vbarbos', 0.2000), (6465616, 'wbarrag', 1.0000), (6465871, 'msanabrd', 0.1429),
        (5926274, 'crodr285', 0.1429), (5812159, 'cvaleta2', 0.3333), (5332120, 'ecanoca2', 0.2500),
        (6062974, 'emedin48', 0.4000), (6233700, 'jfern366', 0.0870), (5665004, 'jmosquez', 0.0556),
        (5989769, 'jrodr523', 0.3077), (5814519, 'jruizme4', 0.1111), (6076081, 'jsanc455', 0.3333),
        (6221844, 'kmaldon6', 0.0000), (5942781, 'lvelas22', 0.1667), (6067890, 'mcast259', 0.2632),
        (6062801, 'vortizb1', 0.1429), (5446797, 'yflorezf', 0.1579), (6028261, 'anava174', 0.2500),
        (5942812, 'asterli', 0.5000), (5998471, 'caspril1', 0.2857), (5989041, 'ddelga43', 0.1818),
        (6201667, 'dgaitan8', 0.2500), (6009907, 'egomezsb', 0.3333), (5901233, 'gdelga19', 0.2857),
        (4919692, 'jcubide9', 0.0909), (6062834, 'jneiram4', 0.0625), (6038972, 'jpiamba1', 0.4000),
        (5989027, 'lherr111', 0.2083), (5948189, 'lrodr294', 0.1176), (6149663, 'lrodr304', 0.0000),
        (5966242, 'smeloov', 0.2143), (6062754, 'vbossat', 0.1429), (6027362, 'mbeltr20', 1.0000),
        (6401316, 'acruzor1', 0.1316), (6390192, 'ctabareg', 0.0000), (4979313, 'dalva148', 0.0000),
        (6237606, 'egutie94', 0.2500), (6189203, 'jbojaca5', 0.2000), (6401314, 'jcruzve5', 0.0000),
        (6038970, 'jdelarot', 0.1739), (6200884, 'jgueva25', 0.0000), (6313228, 'jparrac8', 0.0625),
        (2819386, 'jpulidoo', 0.2381), (6063100, 'jriosro1', 0.0000), (6432051, 'kgomezr8', 0.1333),
        (6392632, 'mgome261', 0.0000), (5812197, 'mvegaro8', 0.1333), (3974163, 'nromer54', 0.2857),
        (6027360, 'sdiazsa8', 0.2222), (6199448, 'spenalo5', 0.1818), (4983773, 'aberna44', 0.5000),
        (6423366, 'amedi101', 0.2000), (6045152, 'arami201', 0.5000), (6398448, 'avelach', 0.1316),
        (6466679, 'briverai', 0.2222), (6430419, 'cgomezpv', 0.3077), (5622874, 'cguerr53', 0.0000),
        (6465869, 'cyepesr', 0.2000), (6423367, 'czerrat', 0.2941), (6430420, 'dgalvis8', 0.3636),
        (6430437, 'dosmagu', 0.1538), (6430406, 'dzamorat', 0.1875), (6392688, 'ebravom3', 0.0938),
        (6357866, 'groblesd', 0.0000), (6154817, 'hacosta7', 0.0000), (6356753, 'hundaca', 0.1429),
        (6359124, 'ibastid', 0.2581), (6423368, 'jduart11', 0.0714), (6430436, 'jhern293', 0.2727),
        (5327757, 'jmende84', 0.1765), (6215709, 'jrodr557', 0.1200), (6427520, 'jsilvagb', 0.3056),
        (6423364, 'kcasti22', 0.2381), (4819748, 'lmateus6', 0.1176), (5962471, 'mariasm8', 0.0952),
        (6201679, 'mpinero8', 0.0909), (6431591, 'mquint78', 0.1111), (6238322, 'nvalencw', 0.0667),
        (6359048, 'ocoromo', 0.1111), (6355056, 'pgiraldn', 0.0952), (6018902, 'ralfonsa', 0.1000),
        (6430417, 'rflorezf', 0.2000), (6404865, 'sbarbos7', 0.1429), (6148624, 'shuertam', 0.0667),
        (5223146, 'slopez27', 0.0800), (6423371, 'smarmol3', 0.0000), (5089636, 'tmarti84', 0.0556),
        (6423365, 'warizam', 0.1765), (6398730, 'ymayorg1', 0.1429), (6359150, 'hcastrof', 0.0000),
        (6466674, 'ahincapb', 0.4444), (6392683, 'arobayoa', 0.1481), (4824017, 'atrianan', 0.0909),
        (5812175, 'avelas63', 0.0435), (6028292, 'durdane1', 0.2500), (4999167, 'eramosco', 0.2353),
        (4823601, 'fescobal', 0.2857), (6234805, 'gacevedb', 0.1875), (6218618, 'jalarc25', 0.2069),
        (4824001, 'jbonil27', 0.1818), (5177528, 'jcalde86', 0.0000), (5303247, 'jgonz502', 0.1905),
        (5861712, 'jhigueri', 0.0000), (6392636, 'jlope407', 0.2941), (6396909, 'jortizgw', 0.1818),
        (5045772, 'jpenagog', 0.2500), (5606127, 'jtovarv', 0.0769), (5709511, 'ksanabr4', 0.0769),
        (6135918, 'lmahechb', 0.2000), (5605433, 'lrendonc', 0.1667), (4999140, 'lropero2', 0.2000),
        (6465620, 'mgarc607', 0.1818), (6397431, 'pcastelk', 0.1000), (6086121, 'pmart212', 0.0000),
        (6244209, 'pprietoq', 0.1429), (5709239, 'smarqu21', 0.1852), (6086107, 'stenasa', 0.2308),
        (5605633, 'ymarino4', 0.1111), (6233702, 'mninoma2', 0.0000), (6085825, 'dsazate', 0.2500),
        (6466600, 'nramir55', 0.3333), (5862737, 'crodr302', 0.0000), (5039712, 'lrodast', 0.5000),
        (6086114, 'bvaquir', 0.2500), (6404870, 'abarrazd', 0.0769), (6220170, 'acelydu1', 0.0000),
        (748952, 'acubillv', 0.0811), (6392644, 'amedin99', 0.1429), (6200900, 'dcarde19', 0.3636),
        (6253102, 'driver38', 0.0769), (6396979, 'dsaenzc', 0.2143), (5225229, 'dvelazq8', 0.1538),
        (6397437, 'jgalvist', 0.0833), (5748454, 'jrami259', 0.3333), (5794085, 'kcarmon3', 0.1905),
        (6045147, 'kcarmon4', 0.2308), (6404869, 'kramir53', 0.2000), (6390222, 'lberna26', 0.2000),
        (6466444, 'lcast126', 0.1667), (6077846, 'macunav', 0.0476), (6392723, 'malbape', 0.0909),
        (6466442, 'mbarre62', 0.2143), (6323503, 'nbastid', 0.0833), (6392715, 'nbeltrai', 0.1875),
        (4804043, 'sbohorq6', 0.0000), (6394132, 'scordob5', 0.1250), (6184543, 'wdiazco2', 0.1875),
        (6294149, 'wvillam1', 0.0714), (6470114, 'yavilan', 0.1250), (6143766, 'ymolano1', 0.2222),
        (6466609, 'jcard101', 0.2500)
) AS T(IdCCMS, Usuario, IMP_Valor);

CREATE CLUSTERED INDEX CIX_TempImp ON #TempImprocedencia(IdCCMS);

-- =========================================================================================
-- 5. TABLA TEMPORAL: LLAMADAS CONTESTADAS (Genesys + Casos Gestionados)
-- =========================================================================================
WITH CTE_Llamadas_Genesys AS (
    SELECT
        b.IdCCMS,
        SUM(TRY_CAST(a.contestadas AS INT)) AS TotalContestadas
    FROM [WFM CMS].[dbo].[tbGenesysLlamadasAgenteCola30Min] a WITH(NOLOCK)
    INNER JOIN #TempHeadCount b 
        ON LOWER(LTRIM(RTRIM(a.Agente))) = b.Usuario
    WHERE a.Fecha >= CASE 
                        WHEN b.IdCCMS IN (6076081, 6233700, 5901233, 6027362) THEN '2026-10-20' 
                        ELSE @BeginPeriod 
                     END 
      AND a.Fecha < @NextDayAfterEnd
      AND (
          REPLACE(LTRIM(RTRIM(a.Cola)), 'VQ_', '') IN (
              'CBU_NLM_Mass_General_THub', 
              'CBU_NLM_Mass_Factura_THub', 
              'CBU_NLM_Mass_Easy_THub',
              'CBU_NLM_Piloto_Cobros_THub', 
              'CBU_NLM_Mass_OTT_General_THub', 
              'CBU_SACP_Soho_BajoV_THub',
              'SACP_Soho_BajoV_THub',
              'CBU_NLM_Canjes_THub', 
              'CBU_NLM_Mass_General_TPer'
          )
      )
    GROUP BY b.IdCCMS
),
ControlDuplicados AS (
    SELECT 
        G.[numeroTicket],
        LOWER(LTRIM(RTRIM(G.[usuario]))) AS usuario,
        H.[Coordinador],
        ROW_NUMBER() OVER (
            PARTITION BY G.[numeroTicket], G.[usuario] 
            ORDER BY G.[entryTime] DESC
        ) AS numFila
    FROM [Kestrel Telecom].[dbo].[tbCasosGestionadosMass] AS G WITH (NOLOCK)
    LEFT JOIN [Kestrel Telecom].[dbo].[tbHeadCountMass] AS H WITH (NOLOCK)
        ON LOWER(LTRIM(RTRIM(G.[usuario]))) = LOWER(LTRIM(RTRIM(H.[usuario])))
    WHERE (
        H.[Coordinador] IN ('Ops_Member_1258', 'Ops_Member_1253', 'Ops_Member_1214', 'Ops_Member_1283', 'Ops_Member_1265')
        OR LOWER(LTRIM(RTRIM(G.[usuario]))) IN ('dleurov', 'jlealhe1', 'lgamboa8', 'lpradar')
    )
      AND TRY_CAST(G.[entryTime] AS DATE) BETWEEN @BeginPeriod AND @EndPeriod
      AND TRY_CAST(G.[fechaCierreCerrados] AS DATE) BETWEEN @BeginPeriod AND @EndPeriod
      AND LOWER(LTRIM(RTRIM(G.[usuario]))) = LOWER(LTRIM(RTRIM(G.[usuarioCierre])))
),
CTE_Llamadas_Casos AS (
    SELECT 
        b.IdCCMS,
        COUNT(c.numeroTicket) AS TotalContestadas
    FROM ControlDuplicados c
    INNER JOIN #TempHeadCount b 
        ON c.usuario = b.Usuario
    WHERE c.numFila = 1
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
INNER JOIN #TempHeadCount b 
    ON LOWER(LTRIM(RTRIM(a.LoginOrigen))) = b.Usuario
WHERE a.InicioLlamada >= CASE 
                            WHEN b.IdCCMS IN (6076081, 6233700, 5901233, 6027362) THEN '2026-10-20' 
                            ELSE @BeginPeriod 
                         END 
  AND a.InicioLlamada < @NextDayAfterEnd
  AND a.Tipo = 'Transfer'
  AND (
      REPLACE(LTRIM(RTRIM(a.ColaOrigen)), 'VQ_', '') IN (
          'CBU_NLM_Mass_General_THub', 
          'CBU_NLM_Mass_Factura_THub', 
          'CBU_NLM_Mass_Easy_THub',
          'CBU_NLM_Piloto_Cobros_THub', 
          'CBU_NLM_Mass_OTT_General_THub', 
          'CBU_SACP_Soho_BajoV_THub',
          'SACP_Soho_BajoV_THub',
          'CBU_NLM_Canjes_THub', 
          'CBU_NLM_Mass_General_TPer' 
      )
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
     
    -- FCR__COLA_Logistica_VDF (Ops_Member_1187: Cola de Logística y Cola General)
    (1.0 - SUM(CASE WHEN a.Cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_THub') THEN a.Rellviidmulti ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN a.Cola IN ('CBU_NLM_Canjes_THub', 'CBU_NLM_Mass_General_THub') THEN a.Llamadasmulti ELSE 0 END), 0)) AS FCR_COLA_Logistica_VDF,

    -- FCR__COLA_GENERAL_VDF (Cola específica General)
    (1.0 - SUM(CASE WHEN a.Cola = 'CBU_NLM_Mass_General_THub' THEN a.Rellviidmulti ELSE 0 END) * 1.0 / 
     NULLIF(SUM(CASE WHEN a.Cola = 'CBU_NLM_Mass_General_THub' THEN a.Llamadasmulti ELSE 0 END), 0)) AS FCR_COLA_GENERAL_VDF
INTO #TempFCR
FROM [Kestrel Telecom].[dbo].[tbMultichannelIntegrado] a WITH(NOLOCK)
INNER JOIN #TempHeadCount b ON a.Agente = b.Usuario
WHERE a.Creationdate >= CASE 
                            WHEN b.IdCCMS IN (6076081, 6233700, 5901233, 6027362) THEN '2026-10-20' 
                            ELSE @BeginPeriod 
                        END 
  AND a.Creationdate < @NextDayAfterEnd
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
    ISNULL(ll.TotalContestadas, 0) AS Llamadas_Contestadas,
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
