// Minimal Groq chat client shared by record.mjs and loop.mjs. Recording only;
// the stage demo never imports this.

import { readFileSync } from 'node:fs';
import { join } from 'node:path';

const URL = 'https://api.groq.com/openai/v1/chat/completions';
const MAX_ATTEMPTS = 5;

export function loadKey(root) {
  if (process.env.GROQ_API_KEY) return process.env.GROQ_API_KEY;
  const envPath = join(root, '.env');
  const line = readFileSync(envPath, 'utf8').split('\n').find((row) => row.startsWith('GROQ_API_KEY='));
  if (!line) throw new Error(`GROQ_API_KEY is missing from ${envPath}`);
  return line.slice('GROQ_API_KEY='.length).trim().replace(/^["']|["']$/g, '');
}

export async function complete(request) {
  const { apiKey, model, messages, tools, temperature, maxTokens, extra } = request;
  const body = { model, temperature, max_tokens: maxTokens, messages, ...extra };
  if (tools) body.tools = tools;

  let lastError = '';
  for (let attempt = 1; attempt <= MAX_ATTEMPTS; attempt += 1) {
    const response = await fetch(URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${apiKey}` },
      body: JSON.stringify(body),
    });
    const data = await response.json();
    if (response.ok) {
      const message = data.choices[0].message;
      return {
        content: message.content || '',
        reasoning: message.reasoning || '',
        tool_calls: (message.tool_calls || []).map((call) => ({
          id: call.id,
          name: call.function.name,
          arguments: JSON.parse(call.function.arguments || '{}'),
        })),
      };
    }
    lastError = `Groq ${response.status} model=${model} attempt ${attempt}/${MAX_ATTEMPTS}: ${JSON.stringify(data)}`;
    if (response.status !== 429 && response.status < 500) break;
    const waitSeconds = Number(response.headers.get('retry-after')) || 3 * attempt;
    process.stderr.write(`[groq] ${lastError} — retrying in ${waitSeconds}s\n`);
    await new Promise((resolve) => setTimeout(resolve, waitSeconds * 1000));
  }
  throw new Error(lastError);
}
