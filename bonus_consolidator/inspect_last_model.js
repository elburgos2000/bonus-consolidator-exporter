const fs = require('fs');
const readline = require('readline');

async function checkPrevResponse() {
  const fileStream = fs.createReadStream('C:/Users/YOUR_USER/.gemini/antigravity/brain/2127604d-dbb6-4dae-80f1-a437c09b8879/.system_generated/logs/transcript_full.jsonl');
  const rl = readline.createInterface({
    input: fileStream,
    crlfDelay: Infinity
  });

  let lastModel = null;
  for await (const line of rl) {
    if (line.includes('"source":"MODEL"') && line.includes('"type":"PLANNER_RESPONSE"')) {
      lastModel = line;
    }
  }
  const obj = JSON.parse(lastModel);
  const content = obj.content || '';
  console.log('Content length:', content.length);
  console.log('Includes 6499290?', content.includes('6499290'));
  const lines = content.split('\n');
  lines.forEach((l, i) => {
    if (l.includes('6499290')) {
      console.log((i+1) + ': ' + l);
    }
  });
}
checkPrevResponse();
