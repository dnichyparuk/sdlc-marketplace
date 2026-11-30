---
id: TK-034
type: task
title: R95 exec tests, docs, site copies and changelog
created: 2026-11-30
resolution: done
closed: 2026-11-30
by: [2026-11-30-w-f4-worker-quiescence-and-stale-hand-back#4, 2026-11-30-w-f4-worker-quiescence-and-stale-hand-back#5]
---

# TK-034: R95 exec tests, docs, site copies and changelog

## Why

The R95 rule and its hook gate need exec-only tests, user docs, site copies and a release note (decision PD-12).

## What

Add the R95 sentinel to WORKER_SENTINELS and a shipStale check in tests/promptfoo/scripts/check-handback-sentinels.js; update the description of tests/promptfoo/datasets/execute-plan-sdlc-dispatch-resilience-exec.yaml; add two cases to tests/promptfoo/datasets/worker-write-guard-exec.yaml (background Bash denied, foreground allowed); one line in docs/skills/execute-plan-sdlc.md and docs/skills/ship-sdlc.md if relevant; byte copies under site/src/content-source/ with cp; CHANGELOG entry. Exec-only configs only.

## Acceptance

- A1: check-handback-sentinels.js fails when an agent file lacks the R95 sentinel or ship SKILL.md lacks the R98 clause.
- A2: worker-write-guard-exec.yaml has a deny case for run_in_background true and an allow case for a foreground call.
- A3: docs/skills pages and site/src/content-source copies are byte-identical to their sources.
- A4: CHANGELOG has an entry for the change.

## Notes

Depends on TK-033. The version bump 0.57.16 to 0.57.17 is done by the ship version step.

## Files in this ticket

<one line per attachment; attachment folders: evidence/, spike/, notes/>
