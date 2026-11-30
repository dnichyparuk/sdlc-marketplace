---
id: TK-033
type: task
title: Worker quiescence rule R95: spec, agent files, ship R98 clause, hook gate
created: 2026-11-30
resolution: done
closed: 2026-11-30
by: [2026-11-30-w-f4-worker-quiescence-and-stale-hand-back#1, 2026-11-30-w-f4-worker-quiescence-and-stale-hand-back#2, 2026-11-30-w-f4-worker-quiescence-and-stale-hand-back#3]
---

# TK-033: Worker quiescence rule R95: spec, agent files, ship R98 clause, hook gate

## Why

Depth-3 execute workers hand back while background Bash jobs still run and hand back a second time when they wake, which lands in the root ship session as a stale "COMPLETE: ..." report (decision PD-12).

## What

Spec first: new R95 in docs/specs/execute-plan-sdlc.md (Acceptance, appendix row) and one sentence in R90; one clause in R98 of docs/specs/ship-sdlc.md (hand-backs from Agent tasks the ship session did not start are stale; no new id). Then rule R95 "Worker quiescence" under `## Hard Constraints` in execute-worker.md, execute-worker-complex.md and execute-worker-batch.md (same wording), the matching wording in ship-sdlc SKILL.md R98, and the hook gate in hooks/worker-write-guard.js.

## Acceptance

- A1: R95 exists in the execute-plan-sdlc spec with an Acceptance line and an appendix row; ids are not renumbered.
- A2: the three worker agent files carry the same R95 wording, including the literal `ALREADY-REPORTED task <id>; no new result`.
- A3: ship spec and SKILL.md R98 name hand-backs from Agent tasks the ship session did not start as stale.
- A4: worker-write-guard.js denies a Bash call of a worker agent_type with `tool_input.run_in_background === true`, reason naming R95; other agents and calls are unchanged.

## Notes

Deferred on purpose: TaskStop of already-reported workers, dispatch nonce checked by ship.js --after, harness change request. Re-verify line numbers at HEAD before editing.

## Files in this ticket

<one line per attachment; attachment folders: evidence/, spike/, notes/>
