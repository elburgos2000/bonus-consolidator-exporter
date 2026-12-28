const fs = require('fs');
let code = fs.readFileSync('build_temp_query.js', 'utf8');

const oldHeadCountPattern = /-- 1\. TABLA TEMPORAL: HEADCOUNT OFICIAL CONSOLIDADO[\s\S]*?CREATE CLUSTERED INDEX CIX_TempHC ON #TempHeadCount\(IdCCMS\);/;

const newHeadCount = `-- 1. TABLA TEMPORAL: HEADCOUNT OFICIAL CONSOLIDADO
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
  AND [Acm] IN ('Ops_Member_1221', 'Ops_Member_1221', 'Ops_Member_1246', 'Ops_Member_1260', 'Ops_Member_1248', 'Ops_Member_1274', 'Ops_Member_1245');

CREATE CLUSTERED INDEX CIX_TempHC ON #TempHeadCount(IdCCMS);`;

code = code.replace(oldHeadCountPattern, newHeadCount);

fs.writeFileSync('build_temp_query.js', code, 'utf8');
console.log('Successfully updated HeadCount in build_temp_query.js!');
