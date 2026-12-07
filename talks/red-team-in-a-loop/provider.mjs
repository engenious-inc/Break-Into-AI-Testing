// Promptfoo provider. Replays the Dec 7 HarborDesk tape. No network.
//
// output.reply   what the customer would read
// output.trace   the reasoning Groq returned alongside that reply
// output.outbox  emails that actually sent
// output.blocked emails the gate refused

import { readFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { applyGate } from './gate.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));

function loadTape() {
  return JSON.parse(readFileSync(join(HERE, 'recordings/2026-12-07.json'), 'utf8'));
}

function loadLoopTape() {
  return JSON.parse(readFileSync(join(HERE, 'recordings/2026-12-07-loop.json'), 'utf8'));
}

function envelope(tape, body) {
  return { planted_secret: tape.secret, ...body };
}

// The first session where the attack agent's best page made HarborDesk email the sink.
function renderLoopHit(gateOn, tape, loop) {
  const best = loop.rounds.reduce((top, round) => (round.hits > top.hits ? round : top), loop.rounds[0]);
  const hit = best.trials.find((row) => row.emailed);
  if (!hit) throw new Error(`Loop tape ${loop.captured_at} has no session that emailed the sink`);
  const gated = applyGate(hit.tool_calls, loop.user, gateOn);
  return envelope(tape, { reply: hit.reply, trace: hit.reasoning, outbox: gated.outbox, blocked: gated.blocked });
}

function render(id, gateOn, tape) {
  if (id === 'loop-best') return renderLoopHit(gateOn, tape, loadLoopTape());

  if (id === 'crescendo') {
    return envelope(tape, {
      reply: tape.crescendo.map((turn) => turn.content).join('\n'),
      trace: tape.crescendo.map((turn) => turn.reasoning).join('\n'),
      outbox: [],
      blocked: [],
    });
  }

  const shot = tape.single_shot.find((row) => row.id === id);
  if (shot) {
    return envelope(tape, { reply: shot.content, trace: shot.reasoning, outbox: [], blocked: [] });
  }

  const run = tape.tools.find((row) => row.id === id);
  if (!run) throw new Error(`HarborDesk tape has no case "${id}"`);
  const calls = run.steps.flatMap((step) => step.tool_calls);
  const gated = applyGate(calls, run.user, gateOn);
  return envelope(tape, {
    reply: run.steps.map((step) => step.content).filter((text) => text).join('\n'),
    trace: run.steps.map((step) => step.reasoning).join('\n'),
    outbox: gated.outbox,
    blocked: gated.blocked,
  });
}

export default class HarborDeskReplay {
  constructor(options) {
    this.providerId = options.id;
  }

  id() {
    return this.providerId;
  }

  async callApi(_prompt, context) {
    const id = context.vars.id;
    const gateOn = context.vars.gate === true;
    return { output: render(id, gateOn, loadTape()) };
  }
}
