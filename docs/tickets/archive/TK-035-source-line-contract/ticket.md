---
id: TK-035
type: task
title: Pin the plan Source line contract
created: 2026-11-30
resolution: done
closed: 2026-11-30
by: [2026-11-30-w-f5-source-line-contract#1, 2026-11-30-w-f5-source-line-contract#2, 2026-11-30-w-f5-source-line-contract#3, 2026-11-30-w-f5-source-line-contract#4]
---

# TK-035: Pin the plan Source line contract

## Why

The plan header `**Source:**` line is rewritten by downstream tools (lift-planning `add-plan`) and can hold extra tokens, but no spec pins how the OpenSpec change is found in it. The two matchers differ: `scripts/skill/execute.js` `buildOpenspec` needs `openspec/changes/<name>/` with the trailing slash, `scripts/lib/plan-critique.js` takes `openspec/changes/` only (decision PD-13).

## What

Spec and docs only, no code change. Pin that the line may hold extra tokens and that the first `openspec/changes/<name>/` token, with the trailing slash, is found anywhere in the line (execute-plan-sdlc R96, plan-sdlc R78, re-check the next free ids at HEAD). The critique matcher stays a looser superset. Exec cases in `execute-prepare-exec.yaml` and `plan-prepare-exec.yaml`; docs `plan-format-reference.md` and `docs/openspec-integration.md`; site byte copies.

## Acceptance

- A1: the execute-plan-sdlc and plan-sdlc specs state that the `**Source:**` line may hold extra tokens and that the first `openspec/changes/<name>/` token, with the trailing slash, is found anywhere in the line.
- A2: an exec case in `execute-prepare-exec.yaml` shows that a multi-token `**Source:**` line gives the right `openspec.specsDir`.
- A3: an exec case in `plan-prepare-exec.yaml` shows that the same line routes to the full review.
- A4: `plan-format-reference.md` and `docs/openspec-integration.md` describe the contract; no script changes.

## Notes

Refused in PD-13: scope-brief-path support for `--from-openspec`; making `fromOpenspec.valid` public. Do not anchor the Source match to the line start.

## Files in this ticket

<one line per attachment; attachment folders: evidence/, spike/, notes/>
