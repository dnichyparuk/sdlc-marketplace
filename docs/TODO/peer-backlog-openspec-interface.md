# Peer backlog request: document the OpenSpec source and detect interface

Peer request (2026-11-28), recorded as an idea; the owner has not decided.

1. Document `**Source:**` as a plan header line that may hold extra tokens, with the OpenSpec path matched anywhere in the line, and pin it with a test. The matches are unanchored at `plugins/sdlc-utilities/scripts/skill/execute.js:611` and `plugins/sdlc-utilities/scripts/lib/plan-critique.js:127` (re-verified at HEAD).
2. Document `plugins/sdlc-utilities/scripts/skill/openspec-step.js detect` fields `isArchived`, `tasksDone`, `tasksTotal` and `fromOpenspec.valid`, with its exit codes, as a stable read-only interface.
3. Optional (unverified): let `plan-sdlc --from-openspec` also take a scope-brief path.
