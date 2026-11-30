#!/usr/bin/env node
'use strict';

const path = require('path');
const fs = require('fs');

const REPO_ROOT = path.resolve(__dirname, '../../..');

// Marker-file guard: confirm REPO_ROOT resolved to the repository root.
const MARKER = path.join(REPO_ROOT, 'CLAUDE.md');
if (!fs.existsSync(MARKER)) {
  process.stderr.write(`Script error: REPO_ROOT marker not found at ${MARKER} — script may have moved\n`);
  process.exit(2);
}

const PLUGIN = 'plugins/sdlc-utilities';
const HANDBACK = 'No hand-back mid-wave (R86)';
const WORKER_SENTINELS = ['`cat >>`', '- Do not run `git worktree add`', 'has a `## Verification` section, run its commands exactly as written', 'A refusal is a stop (execute-plan-sdlc R93).', 'never change the environment or the command to get past it', 'Worker quiescence (execute-plan-sdlc R95).', '`ALREADY-REPORTED task <id>; no new result`'];

function has(rel, sentinels) {
  let content;
  try {
    content = fs.readFileSync(path.join(REPO_ROOT, PLUGIN, rel), 'utf8');
  } catch (err) {
    process.stderr.write(`Script error reading ${rel}: ${err.message}\n`);
    process.exit(2);
  }
  return sentinels.every((s) => content.includes(s));
}

function lacks(rel, strings) {
  let content;
  try {
    content = fs.readFileSync(path.join(REPO_ROOT, PLUGIN, rel), 'utf8');
  } catch (err) {
    process.stderr.write(`Script error reading ${rel}: ${err.message}\n`);
    process.exit(2);
  }
  return strings.every((s) => !content.includes(s));
}

const skill = has('skills/execute-plan-sdlc/SKILL.md', [HANDBACK]);
const waveRunner = has('skills/execute-plan-sdlc/wave-runner-template.md', [HANDBACK]);
const shipStepExecute = has('agents/ship-step-execute.md', [
  'Never end your turn while a worker or wave-runner you dispatched is still running',
]);
const STEP_RETURN = 'Never end your turn while a subagent you dispatched is still running';
const shipStepReview = has('agents/ship-step-review.md', [STEP_RETURN]);
const shipStepReceivedReview = has('agents/ship-step-received-review.md', [STEP_RETURN, 'Do not run `git commit`']);
const shipSkill = has('skills/ship-sdlc/SKILL.md', ['wave-watch']);
const shipStale = has('skills/ship-sdlc/SKILL.md', ['**Stale hand-backs (R98).**', 'or one from an Agent task you did not start']);
const executeStale = has('skills/execute-plan-sdlc/SKILL.md', ['**Stale hand-backs (R91).**']);
const waveRunnerStale = has('skills/execute-plan-sdlc/wave-runner-template.md', ['**Stale hand-backs (R91).**']);
const WAIT = 'wave-progress --wait';
const NO_MONITOR = 'Never start `Monitor`';
const waitSkill = has('skills/execute-plan-sdlc/SKILL.md', [WAIT, '--wait --tasks', NO_MONITOR]);
const waitWaveRunner = has('skills/execute-plan-sdlc/wave-runner-template.md', [WAIT, '--wait --tasks', NO_MONITOR]);
const waitShipStepExecute = has('agents/ship-step-execute.md', [WAIT]);
const workers = {};
for (const name of ['execute-worker', 'execute-worker-complex', 'execute-worker-batch']) {
  workers[name] = has(`agents/${name}.md`, WORKER_SENTINELS);
}
const ARGS = 'put the value of `args:` from the task message (the `step.data.args` string, without its enclosing double quotes) there verbatim (ship-sdlc R99)';
const stepArgs = {};
for (const s of ['commit', 'review', 'received-review', 'version', 'pr', 'execute']) {
  stepArgs[s] = has(`agents/ship-step-${s}.md`, [ARGS]);
}
const ROOT = 'The skill\'s fallback for an absent line (the directory two levels above SKILL.md) does not apply';
const stepRoot = {};
for (const s of ['review', 'received-review', 'version']) {
  stepRoot[s] = has(`agents/ship-step-${s}.md`, [ROOT]);
}
const rrDeferred = has('skills/received-review-sdlc/SKILL.md', ['- D comments deferred (needs discussion or below threshold)']);

const shipStaleKey = has('skills/ship-sdlc/SKILL.md', ['the Agent task you start for the current `dispatch_*` envelope'])
  && lacks('skills/ship-sdlc/SKILL.md', ['ledger entry is already']);
const waitNoReadPoll = lacks('skills/execute-plan-sdlc/wave-runner-template.md', ['`wave-progress --read` poll', 'keep waiting for the worker returns'])
  && lacks('skills/execute-plan-sdlc/SKILL.md', ['keep waiting for the worker returns']);
const WAIT_TARGET = ['--tasks <plan task ids whose worker has not returned, comma-separated>', 'a background task ID is in'];
const waitTarget = {
  skill: has('skills/execute-plan-sdlc/SKILL.md', WAIT_TARGET) && lacks('skills/execute-plan-sdlc/SKILL.md', ['a returned task ID']),
  waveRunner: has('skills/execute-plan-sdlc/wave-runner-template.md', WAIT_TARGET) && lacks('skills/execute-plan-sdlc/wave-runner-template.md', ['a returned task ID']),
};

const ok = shipStaleKey && waitNoReadPoll && skill && waveRunner && shipStepExecute && shipStepReview && shipStepReceivedReview && shipSkill && shipStale && executeStale && waveRunnerStale && waitSkill && waitWaveRunner && waitShipStepExecute && Object.values(workers).every(Boolean) && Object.values(stepArgs).every(Boolean) && Object.values(stepRoot).every(Boolean) && rrDeferred && waitTarget.skill && waitTarget.waveRunner;

process.stdout.write(JSON.stringify({ ok, skill, waveRunner, shipStepExecute, shipStepReview, shipStepReceivedReview, shipSkill, shipStale, executeStale, waveRunnerStale, waitSkill, waitWaveRunner, waitShipStepExecute, shipStaleKey, waitNoReadPoll, workers, stepArgs, stepRoot, rrDeferred, waitTarget }) + '\n');
if (!ok) {
  process.exit(1);
}
