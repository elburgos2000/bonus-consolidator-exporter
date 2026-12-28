const fs = require('fs');
const readline = require('readline');

async function searchTranscript() {
  const fileStream = fs.createReadStream('C:/Users/YOUR_USER/.gemini/antigravity/brain/2127604d-dbb6-4dae-80f1-a437c09b8879/.system_generated/logs/transcript_full.jsonl');
  const rl = readline.createInterface({
    input: fileStream,
    crlfDelay: Infinity
  });

  for await (const line of rl) {
    if (line.includes('"type":"USER_INPUT"')) {
      const obj = JSON.parse(line);
      const content = obj.content || '';
      if (content.includes('tbGenesys') || content.includes('Llamadas_Contestadas') || content.includes('tbFCR') || content.includes('AgenteHistorico') || content.includes('tbAgente')) {
        console.log('User step:', obj.step_index, 'matched keywords! Content snippet:');
        console.log(content.slice(0, 300));
      }
    }
  }
}
searchTranscript();
