# W-F4 Worker Quiescence and Stale Hand-back Implementation Plan

> ARCHIVED / IMPLEMENTED — PR #162, cc2b324

**Commit:** `fix(W-F4): execute-plan-sdlc - worker quiescence and stale hand-backs`
**Goal:**
- Execute workers run every Bash command in the foreground and never hand back while a command still runs (new rule execute-plan-sdlc R95).
- A worker woken after its hand-back replies only with a fixed line that execute R91 and ship R98 drop as stale.
- The ship session also treats a hand-back from an Agent task it did not start as stale (ship R98 clause).
- The worker write guard hook denies a worker Bash call with `run_in_background: true`.
**Architecture:** Spec first (`docs/specs/execute-plan-sdlc.md` R95 and one R90 sentence, `docs/specs/ship-sdlc.md` R98 clause), then one identical R95 bullet in the three worker agent files, the R98 clause in ship-sdlc SKILL.md, a strict `run_in_background === true` check in `hooks/worker-write-guard.js` before the write-pattern classifier, and exec-only tests: three hook cases and new sentinels in `check-handback-sentinels.js`.
**Source:** docs/plans/programme.md#W-F4
**Verification:** `cd tests/promptfoo && npx --yes promptfoo@0.123.1 eval -c promptfooconfig-exec-hooks.yaml -j 1 --no-cache --filter-pattern worker-write-guard` and `cd tests/promptfoo && npx --yes promptfoo@0.123.1 eval -c promptfooconfig-exec.yaml -j 1 --no-cache --filter-pattern execute-plan-sdlc/handback`

---

## Context

**What problem does this change solve?**

- A ship run starts a step agent, which starts execute, which starts workers. A worker is at depth 3.
- Some workers start a Bash command in the background (`run_in_background`, a harness option that returns at once and runs the command later).
- Such a worker hands back while the command still runs. When the command ends, the harness wakes the worker, and the worker hands back a second time.
- That second report ("COMPLETE: ...") lands in the root ship session. The ship session did not start that worker, so the report is stale noise that can confuse it (decision PD-12).

**What prompted this change now?**

- The owner accepted decision PD-12 on 2026-11-28 and scheduled it as unit W-F4 with tickets TK-033 and TK-034.

**What does success look like?**

- The three worker agent files carry rule R95: foreground only, no hand-back while a command runs, a fixed `ALREADY-REPORTED task <id>; no new result` reply for a late wake-up.
- The ship spec and SKILL.md name hand-backs from Agent tasks the ship session did not start as stale.
- The hook denies a worker Bash call with `run_in_background: true`, with a reason naming R95.
- Exec-only tests prove the hook rule and the presence of the new prose.

## Research Findings

All items were re-verified against HEAD `9af6fcc`. Every scope item still reproduces.

- **R95 is free in the execute spec.** `docs/specs/execute-plan-sdlc.md` ends its numbered rules with R94 (line 210, Acceptance line 211). The ship spec has its own, different R95 ("Final fix review"). Ids are per spec, so the new rule is cited as "execute-plan-sdlc R95" (F-spec-r90-r95-r98-handback-rules-1, F-worker-agent-hard-constraints-r95-7).
- **R90 is one long bullet** at line 202 of the execute spec; its Acceptance (line 203) covers every case whose description starts with `worker-write-guard:` (F-spec-r90-r95-r98-handback-rules-3).
- **Issue trail table.** The R94 history row is `| R94 | final spec review record, W-D2 (TK-012) |` near line 454 (F-spec-r90-r95-r98-handback-rules-4). The ship spec R98 history row is `| R98 | stale hand-backs dropped (ledger F-48), #9358 |` near line 632 (F-spec-r90-r95-r98-handback-rules-5).
- **Ship R98 today.** Spec line 221 and SKILL.md line 280 already call a hand-back "from any other Agent task" stale. They do not say that a report from a worker the ship session never started is included. The clause makes that explicit (F-spec-r90-r95-r98-handback-rules-5, -6).
- **Worker agent files.** `## Hard Constraints` is a flat bullet list: lines 93–100 in `execute-worker.md` and `execute-worker-complex.md`, lines 74–82 in `execute-worker-batch.md`. The R93 bullet "A refusal is a stop (execute-plan-sdlc R93)." is the citation style to copy. No agent file mentions `run_in_background`, a trailing `&` or `ALREADY-REPORTED` (F-worker-agent-hard-constraints-r95-1 to -5).
- **The hook.** `plugins/sdlc-utilities/hooks/worker-write-guard.js` `main()` exits 0 for a non-worker `agent_type` (line 427) and a non-Bash tool (line 428), then calls `classifyCommand` (line 432). It never reads `run_in_background`. `hooks/hooks.json` already routes Bash to it (F-worker-write-guard-bash-background-deny-1 to -4).
- **Hook tests.** `tests/promptfoo/datasets/worker-write-guard-exec.yaml` holds 107 cases (`git grep -c "^- description" tests/promptfoo/datasets/worker-write-guard-exec.yaml`), last case `(l89)`. It runs in `tests/promptfoo/promptfooconfig-exec-hooks.yaml` (line 23) (F-worker-write-guard-bash-background-deny-5).
- **Sentinel check.** `tests/promptfoo/scripts/check-handback-sentinels.js` has `WORKER_SENTINELS` (line 18, 5 strings) checked in all three worker files, and `shipStale` (line 56) checks `**Stale hand-backs (R98).**` in ship SKILL.md. The only consumer is the `execute-plan-sdlc/handback:` case of `tests/promptfoo/datasets/execute-plan-sdlc-dispatch-resilience-exec.yaml` (line 12), run by `promptfooconfig-exec.yaml` (line 89) (F-handback-sentinel-tests-docs-mirrors-1 to -3, -10).
- **Coverage baseline.** `tests/promptfoo/baselines/spec-id-coverage.json` records `"asserts": 114` for the hook dataset and ids `R86, R87, R92, R98, R99` for the dispatch-resilience dataset. The check reports only drops, never growth (header of `tests/promptfoo/scripts/check-spec-id-coverage.js`, lines 18–29).
- **Docs and copies.** `docs/skills/execute-plan-sdlc.md` describes the worker completion protocol in "### Per-task completion protocol" (lines 186–198) and has no R95-type rule. `docs/skills/ship-sdlc.md` never mentions stale hand-backs or R98. All four doc and spec files are byte-identical to their copies under `site/src/content-source/` today (`cmp`) (F-handback-sentinel-tests-docs-mirrors-5 to -7).
- **Copy rules.** `.sdlc/config.json` `plan.copyRules` require, for a changed spec or SKILL.md, every companion `.md` of that skill, its doc, its doc's site copy and `site/src/data/skills-meta.ts` in some task's Files (F-handback-sentinel-tests-docs-mirrors-8).
- **CHANGELOG.** `.sdlc/config.json` sets `version.changelog: true`, and the W-F3 commit `c0a349a` shows the ship version step wrote the `[0.57.16]` entry. No plan task wrote it (F-handback-sentinel-tests-docs-mirrors-9).
- **Build and test commands.** Exec-only promptfoo with `-j 1` (pinned `promptfoo@0.123.1`); spec shape with `node plugins/sdlc-utilities/scripts/ci/validate-spec-shape.js --root . --strict`; doc copies with `node tests/promptfoo/scripts/check-docs-copies.js`.

## Deviations & assumptions

| Item | asked | does | why |
|---|---|---|---|
| CHANGELOG entry (TK-034 A4) | no | no task edits `CHANGELOG.md`; the ship version step writes the entry | `version.changelog` is true and the version step wrote the W-F3 entry; a hand-written `[Unreleased]` bullet would duplicate it |
| `docs/skills/ship-sdlc.md` line (TK-034 "if relevant") | no | checked, not changed | the user doc never describes R98 or stale hand-backs; one clause in an undocumented rule needs no user line |
| Third hook case | no | adds a case for a non-worker agent with `run_in_background: true` (allowed) beside the two the ticket names | TK-033 A4 says other agents are unchanged; the case proves it |
| Trailing `&` in the hook | no | the hook checks only the harness parameter; the agent-file rule covers `&` | parsing background jobs from shell text is a large, gap-prone change; recorded as an accepted gap in R95 |
| Spec-id coverage baseline | no | not refreshed | the wave only adds cases and ids; the check reports drops only |

## Key Decisions

- **Deny only `run_in_background === true` over parsing `&` in the command text.** The harness parameter is how a worker starts a background job in practice. A strict boolean test is simple and cannot misfire on a `&&` or a quoted `&`. Text forms (`&`, `nohup`, `setsid`, `bash -c`) stay with the prose rule and are listed as accepted gaps in R95.

- **Check the parameter before the write patterns.** A background call is denied with the R95 reason even when its command is also a write. One reason per call keeps the message clear. The existing R87/R90 reason text stays byte-identical, so the 107 existing cases keep passing.

- **One identical R95 bullet in all three worker files.** The sentinel check reads one string in each file. Same wording keeps the check simple and the files in step. The batch worker uses its first task id in the reply line, stated inside the shared wording.

- **The late reply carries no `COMPLETE:`, `VERIFY:` or `STATUS:` token.** The dispatching layer parses those tokens. Without them the reply cannot be read as a second result; R91 (execute) and R98 (ship) already drop it as stale.

- **No change to execute SKILL.md or wave-runner R91.** R91 already drops a hand-back for a task already recorded. The ALREADY-REPORTED line is such a hand-back. Adding the literal there is not asked for (smallest viable cut).

- **CHANGELOG left to the version step.** See Deviations.

## Decisions taken without the owner

- The CHANGELOG entry comes from the ship version step, not from a plan task (TK-034 A4 is met by the release commit).
- `docs/skills/ship-sdlc.md` gets no new line; it is listed check-only.
- The hook gets a third exec case (non-worker agent, background allowed) to prove TK-033 A4.
- Hook gaps (trailing `&`, `nohup`, `setsid`, `disown`, `bash -c`, a subshell, a non-boolean value) are accepted and written into R95.
- New hook case ids are `(q1)`, `(q2)`, `(q3)`.

## Contract Examples

**Code (Task 3):**

```text
**Contract:**
- shape (code): main() in hooks/worker-write-guard.js gains one check after the tool_name gate: payload.tool_input.run_in_background === true -> deny JSON, exit 0
- names: rule name `run-in-background`; reason prefix `execute-plan-sdlc R95:`
- mirror: the deny object at worker-write-guard.js:434-441
- decisions: strict === true; check before classifyCommand
- sync: three new cases in tests/promptfoo/datasets/worker-write-guard-exec.yaml
```

**Docs (Task 4):**

```text
**Contract:**
- shape (docs): one paragraph after the code block of "### Per-task completion protocol" in docs/skills/execute-plan-sdlc.md
- names: R95, R91, `ALREADY-REPORTED task <id>; no new result`
- sync: site/src/content-source/skills/execute-plan-sdlc.md byte copy via cp
```

**OpenSpec / spec (Task 1):**

```text
**Contract:**
- shape (openspec): ADD execute-plan-sdlc R95 after R94; MODIFY R90 (one sentence); MODIFY ship-sdlc R98 (one clause); two history rows
- names: R95 "Worker quiescence"; no renumbering
- sync: site/src/content-source/specs/{execute-plan-sdlc,ship-sdlc}.md byte copies via cp
```

## Tasks

### Task 1: Spec R95, R90 sentence and ship R98 clause
**Ticket:** TK-033 @2481f63a

**Complexity:** Standard
**Risk:** Low
**Depends on:** none
**Verify:** lint

**Files:**
- Modify: `docs/specs/execute-plan-sdlc.md` — add R95 after R94; one sentence in R90; one Issue trail row
- Modify: `site/src/content-source/specs/execute-plan-sdlc.md` — byte copy via `cp`
- Modify: `docs/specs/ship-sdlc.md` — one clause in R98; R98 Acceptance note; one Issue trail row
- Modify: `site/src/content-source/specs/ship-sdlc.md` — byte copy via `cp`

**Notes:** Spec first (spec-first guardrail): Tasks 2–5 cite these ids. The accepted-gaps list lives in R95 itself so reviewers of Task 3 report only gaps outside it (F-73). Cites F-spec-r90-r95-r98-handback-rules-1, -3, -4, -5, -8.

**Acceptance criteria:**
- [x] `docs/specs/execute-plan-sdlc.md` has the R95 bullet and its Acceptance line directly after the R94 Acceptance line; no other id changes (`git diff` shows no removed `- R<n>:` line).
- [x] R90 ends with the new sentence naming R95.
- [x] The Issue trail table has the R95 row after the R94 row, and the ship spec has the new R98 row after the existing R98 row.
- [x] Ship spec R98 holds the clause `or one from an Agent task the ship session did not start`.
- [x] `node plugins/sdlc-utilities/scripts/ci/validate-spec-shape.js --root . --strict` exits 0.
- [x] `cmp docs/specs/execute-plan-sdlc.md site/src/content-source/specs/execute-plan-sdlc.md` and `cmp docs/specs/ship-sdlc.md site/src/content-source/specs/ship-sdlc.md` exit 0.

**Contract:**
- shape (openspec): ADD R95; MODIFY R90 and ship R98; two history rows. Rendered:

  New lines after the R94 Acceptance line (`  - Acceptance: exec cases `execute-plan-sdlc/wave-runner-overflow/verify-completeness: (R94)`.`):

  ```markdown
  - R95: Worker quiescence. `execute-worker`, `execute-worker-complex` and `execute-worker-batch` run every Bash command in the foreground: they never set the Bash `run_in_background` parameter and never end a command with `&`; a long check gets the Bash `timeout` parameter instead. A worker does not hand back while a command it started still runs. A worker that the harness wakes after its hand-back replies with only the line `ALREADY-REPORTED task <id>; no new result` (a batch worker uses its first task id), with no `COMPLETE:`, `VERIFY:` or `STATUS:` token, so R91 and ship-sdlc R98 drop it as stale. The R90 hook denies a worker Bash call whose `tool_input.run_in_background` is `true`, with a reason naming R95. The hook is a best-effort gate on the harness parameter, not a sandbox. Accepted gaps, which the hook does not deny and the agent-file rule covers: a trailing `&`, `nohup`, `setsid` or `disown` in the command text, a background job inside `bash -c`, `sh -c` or a subshell, and a `run_in_background` value that is not the boolean `true`. Out of scope: stopping already-reported workers with `TaskStop`, and a dispatch nonce checked by `ship.js --after`.
    - Acceptance: exec case `execute-plan-sdlc/handback: …` (R95 sentinels in the three worker files); exec cases `worker-write-guard: (q1)`, `(q2)` and `(q3)`.
  ```

  R90, after its last sentence (`... exits 0 with no output.`), append one sentence:

  ```diff
  - ... Any other agent, a missing `agent_type`, a parse error or a load failure exits 0 with no output.
  + ... Any other agent, a missing `agent_type`, a parse error or a load failure exits 0 with no output. Before the write patterns, the hook denies a worker Bash call whose `tool_input.run_in_background` is `true`, with a reason naming R95 (R95).
  ```

  Ship spec R98:

  ```diff
  - ... (a round-1 `dispatch_review` when R84 or R95 dispatches review again). The ship session prints ...
  + ... (a round-1 `dispatch_review` when R84 or R95 dispatches review again), or one from an Agent task the ship session did not start (a worker or wave-runner that a step agent dispatched, whose late report the harness delivers to the root session). The ship session prints ...
  ```

  Ship R98 Acceptance line becomes: `  - Acceptance: `execute-plan-sdlc/handback:` sentinel case (ship SKILL.md carries the rule and the clause for Agent tasks it did not start).`

  History rows:

  ```markdown
  | R95 | worker quiescence: foreground Bash only, ALREADY-REPORTED late reply, hook gate on run_in_background, W-F4 (TK-033, TK-034, PD-12) |
  | R98 | hand-backs from Agent tasks the ship session did not start are stale, W-F4 (TK-033) |
  ```
- names: R95 "Worker quiescence"; literal `ALREADY-REPORTED task <id>; no new result`.
- mirror: R93 bullet at `docs/specs/execute-plan-sdlc.md:208-209` (rule + Acceptance shape).
- decisions: no `#<digits>` in rule bodies (validate-spec-shape); ids never renumbered.
- sync: `cp docs/specs/execute-plan-sdlc.md site/src/content-source/specs/execute-plan-sdlc.md` and `cp docs/specs/ship-sdlc.md site/src/content-source/specs/ship-sdlc.md`. Fragment grep for the R98 sentence (`git grep -n -F "any other Agent task"`, `"dispatches review again"`) hits only the two specs, ship SKILL.md:280 (Task 2) and archived plan text; no test file stores it.

### Task 2: R95 bullet in the worker agents and R98 clause in ship SKILL.md
**Ticket:** TK-033 @2481f63a

**Complexity:** Standard
**Risk:** Medium
**Depends on:** Task 1
**Verify:** tests

**Files:**
- Modify: `plugins/sdlc-utilities/agents/execute-worker.md` — append the R95 bullet as the last `## Hard Constraints` bullet
- Modify: `plugins/sdlc-utilities/agents/execute-worker-complex.md` — same bullet, same place
- Modify: `plugins/sdlc-utilities/agents/execute-worker-batch.md` — same bullet, last bullet of `## Hard Constraints`
- Modify: `plugins/sdlc-utilities/skills/ship-sdlc/SKILL.md` — R98 paragraph gains the clause

**Notes:** One identical string keeps the Task 5 sentinel simple. The agent files are prompts for workers: the bullet is imperative and short. Behavioural datasets that read these files (`tests/promptfoo/datasets/execute-plan-sdlc.yaml` lines 380, 620, 641, 662, 793, 826) assert nothing about this text; the change is additive. Cites F-worker-agent-hard-constraints-r95-1 to -5, F-spec-r90-r95-r98-handback-rules-6.

**Acceptance criteria:**
- [x] `git grep -c -F "Worker quiescence (execute-plan-sdlc R95)." -- plugins/sdlc-utilities/agents` prints 1 for each of the three worker files.
- [x] `git grep -c -F 'ALREADY-REPORTED task <id>; no new result' -- plugins/sdlc-utilities/agents` prints 1 for each of the three worker files.
- [x] ship SKILL.md line with `**Stale hand-backs (R98).**` still holds `the Agent task you start for the current `dispatch_*` envelope` and now holds `or one from an Agent task you did not start`.
- [x] `node tests/promptfoo/scripts/check-handback-sentinels.js` exits 0 (existing sentinels unbroken).

**Contract:**
- shape (docs): the bullet, byte-identical in the three files, appended after the last bullet of `## Hard Constraints` (in `execute-worker.md` and `execute-worker-complex.md` after `- Do not add features, refactor, or clean up code beyond what the task requires`; in `execute-worker-batch.md` after `- Do not add features, refactor, or clean up beyond what each task requires`):

  ```markdown
  - Worker quiescence (execute-plan-sdlc R95). Run every Bash command in the foreground: never set the Bash `run_in_background` parameter and never end a command with `&`; give a long check the Bash `timeout` parameter instead. Do not hand back while a command you started still runs. If you are woken after you have handed back, reply with only the line `ALREADY-REPORTED task <id>; no new result` (`<id>` is your task id; a batch worker uses its first task id), with no `COMPLETE:`, `VERIFY:` or `STATUS:` line.
  ```

  Ship SKILL.md line 280:

  ```diff
  - ... (a round-1 `dispatch_review` when review runs again under R84 or R95). Print one line ...
  + ... (a round-1 `dispatch_review` when review runs again under R84 or R95), or one from an Agent task you did not start (a worker or wave-runner that a step agent dispatched, whose late report the harness delivers to you). Print one line ...
  ```
- names: `Worker quiescence (execute-plan-sdlc R95).`; `ALREADY-REPORTED task <id>; no new result`; `or one from an Agent task you did not start`.
- mirror: the R93 bullet `- A refusal is a stop (execute-plan-sdlc R93). ...` (execute-worker.md:97).
- decisions: in ship SKILL.md "R95" in the existing parenthesis is ship's own R95; the new clause adds no id.
- sync: wording matches Task 1's R95 and R98 text.

### Task 3: Hook gate for run_in_background and its exec cases
**Ticket:** TK-033 @2481f63a

**Complexity:** Standard
**Risk:** Medium
**Depends on:** Task 1
**Verify:** tests

**Files:**
- Modify: `plugins/sdlc-utilities/hooks/worker-write-guard.js` — header line for R95; background check in `main()` before `classifyCommand`
- Modify: `plugins/sdlc-utilities/hooks/README.md` — one sentence on the R95 background-call deny, appended to the `worker-write-guard.js` paragraph (line 7)
- Test: `tests/promptfoo/datasets/worker-write-guard-exec.yaml` — header comment line 1 now reads `(R90, R95, stdin payload)`; append cases `(q1)`, `(q2)`, `(q3)` after `(l89)`

**Notes:** Threat model and accepted gaps are in spec R95 (Task 1), so review reports only gaps outside that list (F-73). Commands that workers must keep running stay allowed (F-71): the plan Verification commands (`cd tests/promptfoo && npx --yes promptfoo@0.123.1 eval ...`), the heartbeat `node {STATE_SCRIPT} ...` call, and the validator commands all run in the foreground; the new rule fires only on `run_in_background === true`, and case `(q2)` proves a foreground worker call passes. `classifyCommand` and its export stay unchanged. Cites F-worker-write-guard-bash-background-deny-2, -3, -5, -7.

**Acceptance criteria:**
- [x] A worker Bash payload with `"run_in_background":true` gets `permissionDecision: "deny"` with a reason that contains `R95` and `Blocked rule: run-in-background.` (case `(q1)`).
- [x] A worker Bash payload with `"run_in_background":false` and a read-only command produces no output and exit 0 (case `(q2)`).
- [x] A non-worker agent (`sdlc:ship-step-commit`) with `"run_in_background":true` produces no output and exit 0 (case `(q3)`).
- [x] The existing R87/R90 reason string is unchanged (`git diff` shows no change to the `execute-plan-sdlc R87/R90:` line).
- [x] `cd tests/promptfoo && npx --yes promptfoo@0.123.1 eval -c promptfooconfig-exec-hooks.yaml -j 1 --no-cache --filter-pattern worker-write-guard` passes all cases (107 existing + 3 new = 110, from `git grep -c "^- description" tests/promptfoo/datasets/worker-write-guard-exec.yaml`).
- [x] `node tests/promptfoo/scripts/check-spec-id-coverage.js` exits 0 (the hook dataset asserts count grows from the baseline floor 114 to at least 117; no baseline update).

**Contract:**
- shape (code): in `main()`, after `if (payload.tool_name !== 'Bash') process.exit(0);`:

  ```diff
     let out = null;
     try {
  +    if (payload.tool_input && payload.tool_input.run_in_background === true) {
  +      out = JSON.stringify({
  +        hookSpecificOutput: {
  +          hookEventName: 'PreToolUse',
  +          permissionDecision: 'deny',
  +          permissionDecisionReason:
  +            'execute-plan-sdlc R95: workers run every Bash command in the foreground. Blocked rule: run-in-background. Run the command again without run_in_background; give a long check the Bash timeout parameter.',
  +        },
  +      });
  +    } else {
       const command = payload.tool_input && payload.tool_input.command;
       const verdict = classifyCommand(command);
       if (verdict.deny) {
         ...unchanged R87/R90 deny...
       }
  +    }
     } catch {
       out = null; // R90: any failure exits 0 with no output
     }
  ```

  Header comment (after line 4, ` * PreToolUse hook (matcher Bash) — implements execute-plan-sdlc R90 (R87).`): add ` * It also denies a worker Bash call with tool_input.run_in_background === true (execute-plan-sdlc R95).`
- names: rule `run-in-background`; case descriptions below.
- mirror: deny case `(a)` (dataset lines 3–13) and silent case `(g)` (lines 59–65).
- decisions: the existing `classifyCommand` block keeps its current indentation inside the new `else` on purpose, so the R87/R90 reason line shows no diff (acceptance criterion 4); README sentence: `It also denies a worker Bash call whose tool_input.run_in_background is true, with a reason naming execute-plan-sdlc R95.`; strict `=== true`; a background payload without `command` is still denied; the deny is built in `main()`, not in `classifyCommand` (which takes only the command string).
- sync: spec R95 Acceptance names `(q1)`–`(q3)`.
- example: the three cases appended to the dataset:

  ```yaml
  - description: "worker-write-guard: (q1) worker Bash with run_in_background true denied (R95)"
    vars:
      script_path: "repo://plugins/sdlc-utilities/hooks/worker-write-guard.js"
      script_stdin: '{"tool_name":"Bash","agent_type":"sdlc:execute-worker","tool_input":{"command":"npm test","run_in_background":true}}'
    assert:
      - type: javascript
        value: |
          const r = JSON.parse(output);
          if (r.exitCode !== 0) return `FAIL: exit ${r.exitCode}`;
          const o = JSON.parse(r.stdout).hookSpecificOutput;
          return o.permissionDecision === 'deny' && /R95/.test(o.permissionDecisionReason) && /Blocked rule: run-in-background\./.test(o.permissionDecisionReason) || 'FAIL: not denied by run-in-background';

  - description: "worker-write-guard: (q2) worker foreground Bash allowed (R95)"
    vars:
      script_path: "repo://plugins/sdlc-utilities/hooks/worker-write-guard.js"
      script_stdin: '{"tool_name":"Bash","agent_type":"sdlc:execute-worker-complex","tool_input":{"command":"npm test","run_in_background":false}}'
    assert:
      - type: javascript
        value: "JSON.parse(output).exitCode === 0 && JSON.parse(output).stdout === ''"

  - description: "worker-write-guard: (q3) other agent with run_in_background true not affected (R95)"
    vars:
      script_path: "repo://plugins/sdlc-utilities/hooks/worker-write-guard.js"
      script_stdin: '{"tool_name":"Bash","agent_type":"sdlc:ship-step-commit","tool_input":{"command":"npm test","run_in_background":true}}'
    assert:
      - type: javascript
        value: "JSON.parse(output).exitCode === 0 && JSON.parse(output).stdout === ''"
  ```

### Task 4: User doc line for R95 and companion checks
**Ticket:** TK-034 @d953ad82

**Complexity:** Trivial
**Risk:** Low
**Depends on:** Task 1
**Verify:** manual

**Files:**
- Modify: `docs/skills/execute-plan-sdlc.md` — one paragraph after the code block of "### Per-task completion protocol"
- Modify: `site/src/content-source/skills/execute-plan-sdlc.md` — byte copy via `cp`
- Modify: `docs/skills/ship-sdlc.md` — check only, no change expected (no R98 text in the user doc)
- Modify: `site/src/content-source/skills/ship-sdlc.md` — check only, no change expected
- Modify: `site/src/data/skills-meta.ts` — check only, no change expected (no flag or connection change)
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/wave-runner-template.md` — check only, no change expected (R91 already drops a late hand-back)
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/classifying-and-waving-tasks.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/commit-waves.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/openspec-tasks.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/recovering-from-failures.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/spec-compliance-reviewer.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/state-format.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/ship-sdlc/config-format.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/ship-sdlc/entry-modes.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/ship-sdlc/openspec-steps.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/ship-sdlc/reference.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/ship-sdlc/state-format.md` — check only, no change expected

**Notes:** The check-only entries satisfy `plan.copyRules` for the spec and SKILL.md changes; the worker reads each and changes it only if it states a rule that R95 or the R98 clause contradicts.

**Acceptance criteria:**
- [x] `docs/skills/execute-plan-sdlc.md` holds the R95 paragraph directly after the completion-protocol code block.
- [x] `node tests/promptfoo/scripts/check-docs-copies.js` exits 0.
- [x] `node .claude/skills/validate-skill-docs/check-docs-consistency.js` exits 0.

**Contract:** shape (docs): after the fenced block that ends with `STATUS: DONE | DONE_WITH_CONCERNS | NEEDS_CONTEXT | BLOCKED` and before "The dispatching layer — main context in direct mode ...", insert the paragraph `Workers run every Bash command in the foreground (R95): no `run_in_background`, no trailing `&`, a long check uses the Bash `timeout` parameter, and a worker never hands back while a command it started still runs. A worker woken after its hand-back replies only `ALREADY-REPORTED task <id>; no new result`, which the dispatching layer drops as a stale hand-back (R91). The worker write guard hook denies a worker Bash call with `run_in_background: true`.`; names: R95, R91; sync: `cp docs/skills/execute-plan-sdlc.md site/src/content-source/skills/execute-plan-sdlc.md`

### Task 5: R95 and R98 sentinels in the hand-back check
**Ticket:** TK-034 @d953ad82

**Complexity:** Standard
**Risk:** Low
**Depends on:** Task 2
**Verify:** tests

**Files:**
- Modify: `tests/promptfoo/scripts/check-handback-sentinels.js` — two strings appended to `WORKER_SENTINELS`; one string added to the `shipStale` list
- Test: `tests/promptfoo/datasets/execute-plan-sdlc-dispatch-resilience-exec.yaml` — description of the `execute-plan-sdlc/handback:` case names R95

**Notes:** The script already fails (`ok: false`, exit 1) when any `has()` list misses one string, so adding strings to the lists is the whole test change (TK-034 A1). The assertion `r.ok === true` stays; no case is added or removed, so no count changes (`git grep -c "^- description" tests/promptfoo/datasets/execute-plan-sdlc-dispatch-resilience-exec.yaml` stays 2). The description gains id R95, which the coverage check counts as growth only. Cites F-handback-sentinel-tests-docs-mirrors-1, -2, -3.

**Acceptance criteria:**
- [x] `WORKER_SENTINELS` ends with `'Worker quiescence (execute-plan-sdlc R95).'` and `` '`ALREADY-REPORTED task <id>; no new result`' ``.
- [x] `shipStale` checks `'**Stale hand-backs (R98).**'` and `'or one from an Agent task you did not start'`.
- [x] `node tests/promptfoo/scripts/check-handback-sentinels.js` prints JSON with `"ok":true` and exits 0.
- [x] `cd tests/promptfoo && npx --yes promptfoo@0.123.1 eval -c promptfooconfig-exec.yaml -j 1 --no-cache --filter-pattern execute-plan-sdlc/handback` passes.

**Contract:**
- shape (code):

  ```diff
  -const WORKER_SENTINELS = ['`cat >>`', '- Do not run `git worktree add`', 'has a `## Verification` section, run its commands exactly as written', 'A refusal is a stop (execute-plan-sdlc R93).', 'never change the environment or the command to get past it'];
  +const WORKER_SENTINELS = ['`cat >>`', '- Do not run `git worktree add`', 'has a `## Verification` section, run its commands exactly as written', 'A refusal is a stop (execute-plan-sdlc R93).', 'never change the environment or the command to get past it', 'Worker quiescence (execute-plan-sdlc R95).', '`ALREADY-REPORTED task <id>; no new result`'];
  ```

  ```diff
  -const shipStale = has('skills/ship-sdlc/SKILL.md', ['**Stale hand-backs (R98).**']);
  +const shipStale = has('skills/ship-sdlc/SKILL.md', ['**Stale hand-backs (R98).**', 'or one from an Agent task you did not start']);
  ```

  ```diff
  -- description: "execute-plan-sdlc/handback: R86/R87/R92/R98/R99 sentinels present in skill, wave-runner, the ship step agents, ship-sdlc and the three workers"
  +- description: "execute-plan-sdlc/handback: R86/R87/R92/R95/R98/R99 sentinels present in skill, wave-runner, the ship step agents, ship-sdlc and the three workers"
  ```
- names: `WORKER_SENTINELS`, `shipStale`.
- mirror: the R93 sentinel strings at `check-handback-sentinels.js:18`.
- decisions: keep the `execute-plan-sdlc/handback` description prefix (spec Acceptance lines and the filter use it).
- sync: strings match Task 2 byte for byte.

## Guardrail Compliance

| Guardrail | Severity | Status | Rationale |
|---|---|---|---|
| test-coverage-required | error | PASS | Hook task adds cases q1-q3; prose changes are covered by new sentinels and the updated handback case description |
| no-ci-bypass | error | PASS | No step skips or disables CI checks |
| no-auto-eval | error | PASS | Only exec-only configs with filtered, targeted runs; no retry loops |
| skill-docs-required | error | PASS | No new SKILL.md is created |
| no-scope-creep | warning | PASS | Tasks map to TK-033/TK-034; the third hook case is justified in Deviations |
| single-responsibility-tasks | warning | PASS | Each task has one deliverable; Task 2 is the one rule's prose in the worker files and ship SKILL.md |
| scripts-over-llm-logic | error | PASS | A deterministic hook enforces the gate; prose covers only the gaps a script cannot reach |
| yagni | warning | PASS | No speculative abstractions; text-form gaps are explicitly not built |
| cross-skill-consistency | error | PASS | Execute spec, worker agents and ship spec/SKILL.md are updated together with sentinels |
| pr-link-github-issue | error | PASS | W-F4, TK-033 and PD-12 are internal ids, not GitHub issues; the rule does not apply |
| dry | warning | PASS | The identical bullet in the three agent files is deliberate and checked by one sentinel |
| kiss | warning | PASS | Strict `=== true` check; no `&` parsing |
| spec-first | error | PASS | Task 1 updates the specs and Tasks 2-5 depend on it |
| project-agnostic | error | PASS | Changes are in plugin hook, agents and skills; site and docs edits are mirrors |
| flag-coherence-cross-skill | error | PASS | No prepare-script flag gates are introduced |
| no-opposite-logical-vectors | error | PASS | No divergent gate phrasing is introduced |
| flag-resolution-single-source | warning | PASS | No contractual flag is added or re-derived |
| state-premise | error | PASS | Context states the problem: late second hand-backs from backgrounded workers reach the ship session |
| smallest-viable-cut | warning | PASS | Deviations and Key Decisions justify extras and exclusions |
| failure-audience | warning | PASS | The ship root session is named as confused by stale reports |
| explicit-non-goals | warning | PASS | Non-goals are listed in Deviations and in the R95 out-of-scope and accepted-gaps text |
| ambiguity-stops-and-asks | error | PASS | The hook parameter versus text parsing choice is recorded in Key Decisions |
| state-machine-idempotency | error | PASS | No migration, init or preflight logic is modified |
| agent-dispatch-script-driven | error | PASS | No agent dispatch parameters are added or overridden |
| flag-semantic-consistency-cross-skill | error | PASS | No new CLI flag in a prepare script; run_in_background is a harness parameter |
| workspace-mode-compatibility | error | PASS | The hook is stateless, reads stdin and uses no paths or state, so it behaves the same in branch and worktree modes |
| prompt-cache-hit-ratio | warning | PASS | Static text only; no volatile bytes are introduced |

## Suggested Review Dimensions

### UPDATE: runtime-contract (B1)

**Why:** Task 2 adds the R98 clause 'or one from an Agent task you did not start' to `plugins/sdlc-utilities/skills/ship-sdlc/SKILL.md` and a fixed late-reply line to the worker hand-back protocol.

**Severity hint:** high

**Patch:** Check that the hand-back contract (the `ALREADY-REPORTED task <id>; no new result` reply with no COMPLETE/VERIFY/STATUS token, and ship R98 treating hand-backs from Agent tasks it did not start as stale) is consistent across the worker agents, `ship-sdlc/SKILL.md` and the sentinel check.

**Action (dimension):** edit `.sdlc/review-dimensions/runtime-contract.md` — Check that the hand-back contract (the `ALREADY-REPORTED task <id>; no new result` reply with no COMPLETE/VERIFY/STATUS token, and ship R98 treating hand-backs from Agent tasks it did not start as stale) is consistent across the worker agents, `ship-sdlc/SKILL.md` and the sentinel check.

**Action (Copilot mirror, X1):** regenerate .github/instructions/runtime-contract.instructions.md per setup-sdlc/setup-dimensions.md Step 8 transform

### UPDATE: security-review (B1)

**Why:** Task 3 changes the hook contract in `plugins/sdlc-utilities/hooks/worker-write-guard.js` so that a worker Bash call with `run_in_background: true` is denied with an R95 reason.

**Severity hint:** high

**Patch:** Check that the worker-write-guard hook denies only a strict `run_in_background === true` before the write classifier. Check that the accepted gaps (trailing `&`, `nohup`, `bash -c`) stay documented in R95.

**Action (dimension):** edit `.sdlc/review-dimensions/security.md` — Check that the worker-write-guard hook denies only a strict `run_in_background === true` before the write classifier. Check that the accepted gaps (trailing `&`, `nohup`, `bash -c`) stay documented in R95.

### UPDATE: code-quality (U1)

**Why:** Tasks 1, 2 and 4 edit many `.md` files (for example `docs/specs/execute-plan-sdlc.md` and the three `plugins/sdlc-utilities/agents/execute-worker*.md` files) that the dimension's current triggers do not match.

**Severity hint:** medium

**Patch:** add trigger `**/*.md`

**Action (dimension):** edit `.sdlc/review-dimensions/code-quality.md` — add trigger `**/*.md`

_1 additional candidates suppressed_

## Verification Scorecard

| Dimension | CRITICAL | WARNING | SUGGESTION | PASS |
|---|---|---|---|---|
| Completeness | 0 | 1 | 1 | 0 |
| Correctness | 0 | 0 | 0 | 1 |
| Coherence | 0 | 0 | 0 | 1 |

### Traceability

*(Matrix built from requirements checklist — requirement inventory unavailable)*

| Requirement | Covering task(s) | Status |
|---|---|---|
| 1 R95 spec rule, Acceptance line, appendix row, one sentence in R90 | Task 1 | covered |
| 2 Three worker agent files carry the R95 wording under Hard Constraints | Task 2 | covered |
| 3 Ship spec R98 clause and ship SKILL.md R98 clause | Task 1, Task 2 | covered |
| 4 worker-write-guard.js denies a worker Bash call with run_in_background true | Task 3 | covered |
| 5 check-handback-sentinels.js R95 and R98 sentinels, dataset description updated | Task 5 | covered |
| 6 worker-write-guard-exec.yaml deny and allow cases | Task 3 | covered |
| 7 docs/skills pages and site content-source copies byte-identical | Task 1, Task 4 | covered |
| 8 CHANGELOG entry (delegated to the ship version step) | — | partial |

**Verdict:** …Ready for archive (with noted improvements).

## Final Shape

- The execute spec has rule R95 "Worker quiescence", with its accepted hook gaps, and R90 points to it.

- The ship spec and ship SKILL.md say that a report from an Agent task the ship session did not start is stale.

- The three worker agent files end their hard constraints with the same R95 bullet.

- The worker write guard hook denies a background Bash call from a worker with an R95 reason. All other calls behave as before.

- Exec-only tests cover the hook rule (three new cases) and the new prose (sentinels).

- The user doc for execute-plan-sdlc explains R95 in one paragraph. Every changed doc and spec has a byte-identical site copy.

- The ship version step bumps 0.57.16 to 0.57.17 and writes the CHANGELOG entry.

## OpenSpec Appendix

Not applicable — no OpenSpec change
