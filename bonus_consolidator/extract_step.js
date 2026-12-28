const fs = require('fs');
const readline = require('readline');

async function processLineByLine() {
  const fileStream = fs.createReadStream('C:/Users/YOUR_USER/.gemini/antigravity/brain/2127604d-dbb6-4dae-80f1-a437c09b8879/.system_generated/logs/transcript_full.jsonl');
  const rl = readline.createInterface({
    input: fileStream,
    crlfDelay: Infinity
  });

  for await (const line of rl) {
    if (line.includes('"step_index":561')) {
      const obj = JSON.parse(line);
      fs.writeFileSync('step_561_content.txt', obj.content);
      console.log('Saved step 561 content, length:', obj.content.length);
      break;
    }
  }
}
processLineByLine();
