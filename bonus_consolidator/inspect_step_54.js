const fs = require('fs');
const readline = require('readline');
const rl = readline.createInterface({
  input: fs.createReadStream('C:/Users/YOUR_USER/.gemini/antigravity/brain/2127604d-dbb6-4dae-80f1-a437c09b8879/.system_generated/logs/transcript_full.jsonl')
});

rl.on('line', (line) => {
  if (line.includes('"step_index":56') || line.includes('"step_index":57')) {
    const obj = JSON.parse(line);
    console.log('Step:', obj.step_index, 'Source:', obj.source);
    if (obj.content) {
      console.log(obj.content.substring(0, 1500));
    }
  }
});
