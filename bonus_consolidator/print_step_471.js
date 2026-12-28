const fs = require('fs');
const readline = require('readline');

async function printStep() {
  const fileStream = fs.createReadStream('C:/Users/YOUR_USER/.gemini/antigravity/brain/2127604d-dbb6-4dae-80f1-a437c09b8879/.system_generated/logs/transcript_full.jsonl');
  const rl = readline.createInterface({
    input: fileStream,
    crlfDelay: Infinity
  });

  for await (const line of rl) {
    if (line.includes('"step_index":368')) {
      const obj = JSON.parse(line);
      const content = obj.content;
      const idx = content.indexOf('CTE_FCR AS (');
      console.log('--- CTE_FCR FROM clause from STEP 368 ---');
      console.log(content.substring(idx + 2400, idx + 3800));
      break;
    }
  }
}
printStep();
