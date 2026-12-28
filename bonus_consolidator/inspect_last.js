const fs = require('fs');
const readline = require('readline');

async function processLineByLine() {
  const fileStream = fs.createReadStream('C:/Users/YOUR_USER/.gemini/antigravity/brain/2127604d-dbb6-4dae-80f1-a437c09b8879/.system_generated/logs/transcript.jsonl');
  const rl = readline.createInterface({
    input: fileStream,
    crlfDelay: Infinity
  });

  const lines = [];
  for await (const line of rl) {
    lines.push(line);
  }
  const lastUserSteps = lines.filter(l => l.includes('"type":"USER_INPUT"'));
  console.log('Total user steps:', lastUserSteps.length);
  const lastStep = JSON.parse(lastUserSteps[lastUserSteps.length - 1]);
  console.log('Last user step index:', lastStep.step_index);
  console.log('Last user step keys:', Object.keys(lastStep));
  console.log('Content:', lastStep.content);
  console.log('Media:', JSON.stringify(lastStep.media, null, 2));
}
processLineByLine();
