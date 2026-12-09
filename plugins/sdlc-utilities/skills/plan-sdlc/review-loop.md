# plan-sdlc — review loop (Steps 5–6)

Read by SKILL.md after Step 4 for full-pipeline runs, including a Lightweight run that R73 escalated; Lightweight runs without escalation skip this file. Steps 3, 4, 6.5, 6.6 and 7 stay in SKILL.md, so "the Step 3 dispatch rule", "the Step 3 round" and "the run-time table in Step 3" below refer to SKILL.md.

## Step 5 (CRITIQUE): Plan Review Loop — Multi-Lens Fan-Out <!-- R36 -->

Skip on the Lightweight route without escalation (Step 0 routing, R73).

**Review route (first iteration):** run as one plain Bash call

```bash
node "<PLUGIN_ROOT>/scripts/skill/plan.js" tier --plan "<PLAN_PATH>"
```

and keep its `review` (R36): `review.route` is `fan-out` or `single`, and `review.lenses` names the lenses to dispatch (`all` is `reviewerDispatch`, otherwise the named `lensReviewers[]` entries). A non-zero exit code means stop and invoke `error-report-sdlc`. Later iterations take the lenses from `diff-material`'s `dispatch.lenses` when the Step 6 fixes were material, and from its `review.lenses` when they were not, so a review-route flip takes effect in every later round (the orchestrator runs `diff-material`; on the fallback path you run it in Step 6).

**Before the first round:** Write `JSON.stringify(openspecContext.requirements)` once to `<critiqueDir>/inventory.json` when it is non-null, and Gate A's JSON to `<critiqueDir>/gate-a.json` when Gate A ran. The merge passes `--inventory` and `--gate-a` for the files that exist.

**Critique round (R75), one per iteration k (k = 1, 2, 3):** Dispatch `critiqueDispatch` (P26) once, as in the Step 3 round, with `description: "plan critique step5"` and:

```
ROUND: step5
ITER: <k>
DISPATCH: {"lanes":[],"lenses":[<review.lenses from plan.js tier, each in double quotes>]}
CARRY: <critiqueDir>/iter-<k-1>
BEFORE_PLAN: <none at k = 1; <critiqueDir>/iter-<k-1>/plan-before.md from k = 2>
G17_NOT_RUN: <true when a round returned g17NotRun: true, else false>
```

plus the other Step 3 lines (`CRITIQUE_DIR`, `PLAN_FILE_PATH`, `PREPARE_OUTPUT`, `AUTHOR_MODEL` and the run-time values). `CARRY` is `<critiqueDir>/iter-0` at k = 1. From k = 2 the orchestrator runs `diff-material` on `BEFORE_PLAN` and the plan: on a material change it dispatches `diff-material`'s `dispatch` (lanes and lenses in one message, R64) instead of `DISPATCH`, and that merged dispatch still counts as one iteration. Read only the returned fenced `json` block, never `merged.json`. By `status`:

- `no-agent-tool`: run the iteration by **Fallback dispatch (no-agent-tool)** below.
- `error`: stop and invoke `error-report-sdlc` with `summary` as the error (E9).
- `guardrail-block`: an error-severity guardrail (G14) failed in a merged re-dispatch. Do NOT route it silently into Step 6: show the R19 menu, the guardrail-block harden offer of Step 4 (offer **harden** alongside the user-revision options; dispatch `Skill(harden-sdlc)` with `--failure-text "Plan blocked by error-severity guardrail <id>: <description> — <rationale>"`, `--skill plan-sdlc`, `--step "Step 5 — merged re-dispatch"`, `--operation "error-severity guardrail block"` only if the user selects harden, suppressed when `--auto` is set), then run Gate B and Step 6. <!-- R19 -->
- `max-iterations`: run Gate B, then show the max-iterations menu under **Review loop** below.
- `ok`: run Gate B; `lensStatus` `Approved` with `blockingCount` 0 is Approved, otherwise Issues Found with the lines of `summary` as the issues.

Increment the iteration counter by 1 per round. `guardrailsEvaluated` and `critiqueRan` are NOT re-written (once-per-run checkpoints, see Step 3).

**Plan quality presets** (`--quality`, A4; values are tuning, `docs/cost-tiers.md` §5):

| Preset | Lanes | Lens / reviewer model | Lens / reviewer effort |
|---|---|---|---|
| `speed` | agent-file defaults | `sonnet` | `low` |
| `balanced` (default) | agent-file defaults | opposite of the plan author's model (R8: `opus` when the author ran on sonnet, else the agent file's `sonnet`) | agent-file default |
| `quality` | agent-file defaults | `opus` | `high` |

`speed` and `quality` pass a fixed model whatever the plan author ran on, so they waive the R8 opposite-model rule; only `balanced` keeps it. `full` and `minimal` are deprecated aliases of `speed` and `quality`. The orchestrator applies the R8 rule from `AUTHOR_MODEL`.

**Gate B — Verification Scorecard:** <!-- implements R40, R42, R44 -->

After each round, with `iterDir` from the round's return (`<ITER_DIR>` on the fallback path), run as one plain Bash call, adding `--no-guardrails` when `activeGuardrails` is empty, as in Step 4:

```bash
node "<PLUGIN_ROOT>/scripts/skill/plan.js" splice --plan "<PLAN_PATH>" --merged "<iterDir>/merged.json"
```

It writes `scorecard.markdown` verbatim to the plan file, replacing any previous `## Verification Scorecard` section (regenerated each iteration, R44), and re-writes Guardrail Compliance and Suggested Review Dimensions from that file's lane results; a section whose data is null in that file is left untouched. Placement: immediately after the last Task block, or after `## Suggested Review Dimensions` when that section exists, or after `## Guardrail Compliance` if no Suggested Review Dimensions. A non-zero exit means stop: remove `<critiqueDir>` (P22) and invoke `error-report-sdlc` (E9). The script builds the dimension table from the lens issues' `severity` and `dimension`, the traceability matrix (inventory rows with `--inventory`; otherwise the lens rows under the note *(Matrix built from requirements checklist — requirement inventory unavailable)*), and the verdict from lens and Gate A severities with the verbatim labels: any CRITICAL → *"…Fix before archiving."*; no CRITICAL, any WARNING → *"…Ready for archive (with noted improvements)."*; otherwise *"All checks passed. Ready for archive."* <!-- R40, R48, R51 -->

**Review loop:**
- Approved → Step 6 is a no-op, proceed to Step 6.5 (hard gates 6.5 and 6.6 run before Step 7)
- Issues found → go to Step 6
- Max 3 iterations (status `max-iterations`, or the 3rd iteration with issues on the fallback path) → use AskUserQuestion to surface unresolved issues to user. Offer **harden** (run `/harden-sdlc` to analyze why this failed and propose stronger guardrails / dimensions / instructions that would catch it earlier next time — opt-in, no surface is edited without your approval) alongside the existing escalation options. When the user selects **harden** (interactive mode only — suppressed when `--auto` is set), dispatch `Skill(harden-sdlc)` with `--failure-text "Plan reviewer loop did not converge after 3 iterations. Outstanding issues: <union-of-blocking-issues-across-all-lenses>"`, `--skill plan-sdlc`, `--step "Step 5 — review loop"`, `--operation "reviewer-loop max iterations"`. Implements R19.
- When the loop ends (Approved, or the max-iterations path resolved), before Step 6.5, run once:

  ```bash
  node "<PLUGIN_ROOT>/scripts/skill/plan.js" splice --plan "<PLAN_PATH>" --critique-dir "<critiqueDir>" [--no-guardrails]
  ```

  Pass `--no-guardrails` exactly when `activeGuardrails` is empty (the Step 3 decision for the whole run). It writes only `## Guardrail Compliance`, from the newest critique result that holds a guardrail lane (R77). A non-zero exit means stop: remove `<critiqueDir>` (P22) and invoke `error-report-sdlc` (E9). <!-- R77 -->

### Fallback dispatch (no-agent-tool)

Used only when a round returned `status: "no-agent-tool"`: you run the iteration yourself in `<ITER_DIR>` = `<critiqueDir>/iter-<k>`, then continue at Gate B above.

**Rerun lanes (R76):** at iteration 1, before the dispatch, run `node "<PLUGIN_ROOT>/scripts/skill/plan.js" diff-material --before "<PLAN_PATH>" --after "<PLAN_PATH>" --prev-dir "<critiqueDir>/iter-0"` as one plain Bash call and dispatch the lanes of its `dispatch.lanes` together with the lenses, by the Step 3 dispatch rule; on a non-zero exit dispatch every Step 3 lane and merge without `--carry` (E9). In a later non-material round, dispatch the lanes of the kept `dispatch.lanes` together with the `review.lenses`. Pass the dispatched lanes as `--lanes` to the merge. <!-- R76 -->

**Material change detection and merged re-dispatch:** <!-- implements R64 -->

When `materialChangeDetected` is true (set by the Step 6 IMPROVE pass — see below), dispatch Step 3 lanes AND Step 5 lens reviewers in a SINGLE message as parallel Agent tool calls. This merged dispatch counts as **one** iteration of the existing review loop — the iteration counter increments by 1, not 2, and the max-3 cap fires normally. <!-- R8, R-c1 -->

- **Dispatch contents:** run the Step 3 deterministic-check block in this iteration's `<ITER_DIR>` (the PF checks always re-run), then dispatch in one message the lanes in `diff-material`'s `dispatch.lanes` and the lenses in its `dispatch.lenses` from Step 6 (same skip rules; `all` is the single reviewer). `dispatch` already resolves `["*"]` (a `taskCount` or `reviewRoute` change) to every lane and the after plan's lens set. Each agent uses the dispatch parameters, template variables and model rules of Step 3 (lanes) and Step 5 (lenses).
- **Await barrier:** do not consolidate or advance until exactly N = (lanes dispatched + M lenses) results are collected; if a dispatch is backgrounded, keep awaiting across completion notifications. Never consolidate on partial or zero returns. <!-- R-orchestrator-await, R-c1 -->
- **Merge:** write each lane's JSON to `<ITER_DIR>/<lane name>.json` and each lens's to `<ITER_DIR>/lens-<lens>.json`, then run `merge-lanes` once on that directory with `--lanes` set to the re-dispatched lanes and `--lenses` to the re-dispatched lenses (either may be `""`), `--no-guardrails` exactly as in Step 3, `--plan "<PLAN_PATH>"` (the copy check, R71(d)), `--carry "<critiqueDir>/iter-<k-1>"` unless `affectedLanes` is `["*"]` (everything is re-dispatched, so nothing is carried) so the results of the lanes and lenses not re-dispatched carry over (R67), plus `--inventory`, `--gate-a` and `--g17-not-run` as in the lens merge below. `issues` in `merged.json` is the unified blocking-issue set (lane, lens and cross-source dedup are done by the script).
- **G17 on re-dispatch (advisory only):** `g17Findings` from the re-dispatch reach the plan only through the Gate B splice; they never block.
- **Guardrail-block gate preservation:** guardrail-compliance (G14) issues in the re-dispatch's `merged.json` are scanned the same way Step 4 scans them. If any error-severity guardrail violation is present in the re-dispatch merge, show the R19 menu of the `guardrail-block` status above before proceeding with Step 6 fixes. This preserves R19 across the merged re-dispatch path. <!-- R19 -->
- **Clear flag:** set `materialChangeDetected = false` after the merged issue set is assembled.

When `materialChangeDetected` is false (or unset), dispatch only the Step 5 lens reviewers as below (normal path).

<!-- fan-out-dispatch: await-barrier-required -->
**When `review.route` is `fan-out` — Multi-lens fan-out:** Dispatch the `lensReviewers[]` entries (P17) named in `review.lenses` (first iteration, from `plan.js tier`) in a SINGLE message as parallel Agent tool calls. Do not dispatch them sequentially. <!-- R-orchestrator-await, R36 -->

**Await barrier:** collect exactly N lens results (N = lenses dispatched) before consolidating or advancing; if a dispatch is backgrounded, keep awaiting across completion notifications. Never consolidate on partial or zero returns. <!-- R-orchestrator-await, R-c1 -->

For each `lensReviewers[]` entry, dispatch by the Step 3 dispatch rule: `subagent_type: entry.agent`, `description: "plan lens <entry.lens>"`, `prompt`: one `NAME: value` line per name in `entry.inputNames`, the value from `entry.presetInputs` when present (`LENS` and `LENS_FOCUS` are preset), otherwise from the run-time table in Step 3. Pass `model: entry.dispatchModel` and `effort: entry.dispatchEffort` only when non-null; per-invocation parameters override the agent file. When `entry.dispatchModel` is null (the `balanced` preset), pass `model: opus` only when the plan author ran on sonnet (R8). <!-- R36, R8, P17 -->

When `entry.agentPath` is null, skip that lens and log it by the Step 3 learnings-log rule in SKILL.md. Continue with remaining lenses. When the round ran through the critique orchestrator, it returns these lenses in `skipped`: log each entry, and the G17-not-run line, by that rule.

**No `isolation` parameter on lens reviewer dispatches:** lenses read the plan file by absolute path, and a worktree copy would read a stale or absent file.

**Merge lens reviewer results (per iteration):** Write each lens's final fenced `json` block verbatim to `<ITER_DIR>/lens-<lens>.json` with the Write tool (`lens-all.json` for the single reviewer). Then run (omit an option whose file was not written):

```bash
node "<PLUGIN_ROOT>/scripts/skill/plan.js" merge-lanes --dir "<ITER_DIR>" --lanes "<lanes dispatched in this iteration, comma-separated, or empty>" --lenses "<lens names dispatched, comma-separated, or all>" --inventory "<critiqueDir>/inventory.json" --gate-a "<critiqueDir>/gate-a.json" [--carry "<critiqueDir>/iter-<k-1>"] [--no-guardrails] [--g17-not-run] [--summary-out "<SUMMARY_PATH>" --summary-step 5 --summary-iteration <k>] --compact
```

`--lanes` names the lanes this iteration dispatched (the rerun lanes of **Rerun lanes (R76)** above; empty when there are none). `--carry` copies the previous iteration's results of the lanes and lenses not re-dispatched (`iter-0` at the first iteration) into this one, so a later merged re-dispatch can carry them (R67); pass it in every iteration except on the E9 path of **Rerun lanes (R76)**, where every Step 3 lane was dispatched. Pass `--no-guardrails` exactly as in Step 3, and `--g17-not-run` when g17-prepare exited non-zero earlier in this run (R31). Pass the `--summary-*` flags only when `critiqueSummary` is present in the prepare output (`SUMMARY_PATH`, SKILL.md Step 0; R79): each round then appends its issues to the summary file, and the same flags go on the merged re-dispatch merge above; without `critiqueSummary` the call is unchanged. <!-- R76, R79 -->

Run it as one plain Bash call; a non-zero exit code in the tool result means stop and invoke `error-report-sdlc`. `--compact` writes `<ITER_DIR>/merged.json` and prints `{ blockingCount, lensStatus, verdict, guardrailErrors, summary }`. Decide the iteration as for the `ok` status above: `lensStatus` `Approved` with `blockingCount` 0 is Approved, otherwise Issues Found with the lines of `summary` as the issues, so a rerun lane that still blocks blocks the iteration (R76). `lens.recommendations` in `merged.json` holds the recommendations. Increment the iteration counter by 1 only after the await barrier above is satisfied (exactly N results collected, N = lanes plus lenses dispatched); never on partial or zero returns. <!-- R36, R-orchestrator-await, R-c1 -->

When `review.route` is `single`, dispatch one reviewer, `reviewerDispatch` (P25), by the same rule, including the R8 author rule (`description: "plan review"`). Its JSON goes to `<ITER_DIR>/lens-all.json` and merge-lanes runs with `--lenses all`.
When `reviewerDispatch.agentPath` is null, do not dispatch it; log it as for a lens and still run merge-lanes with `--lenses all`, which reports the missing result as a blocking lens failure (P25).

## Step 6 (IMPROVE): Apply Review Fixes

Fix each blocking issue identified by the reviewer (the lines of the round's `summary`, or `lens.issues` and `issues` of `merged.json` on the fallback path). Rewrite the plan file with fixes applied. If any revision changes the scope or approach from what was originally recorded, update the `## Deviations & assumptions` table accordingly.

**Gate B verdict wiring:** The Gate B Verification Scorecard verdict (the round's `verdict`) is treated as an additional blocking-issue source using the same `Issues Found` path. This avoids divergent gate phrasing (`no-opposite-logical-vectors` guardrail) — the CRITICAL verdict does not have a separate code path; it injects findings into the same blocking-issue set that the `Issues Found` path already processes. <!-- implements R41 -->

- When the Gate B verdict is CRITICAL: inject the scorecard CRITICAL findings into the blocking-issue list as if they were additional `Issues Found` findings. The plan enters Step 6 IMPROVE with these injected findings. The iteration counter (max 3) continues normally — Gate B CRITICAL does not create a new loop or counter.
- When the Gate B verdict is WARNING or SUGGESTION: no injection into Step 6. Caveats remain in the plan file. Proceed to Step 6.5 / Step 7 normally.
- When the Gate B verdict is PASS (clean): proceed normally.

**Material change detection:** <!-- implements R64 -->

Before rewriting the plan file, copy it, with `<ITER_DIR>` = `<critiqueDir>/iter-<k>` (this iteration's `iterDir`):

```bash
cp "<PLAN_PATH>" "<ITER_DIR>/plan-before.md"
```

The next round passes this file as `BEFORE_PLAN`, and the orchestrator runs `diff-material` on it: you do not run it yourself. On the fallback path only, after the plan file is rewritten with the Step 6 fixes, run:

```bash
node "<PLUGIN_ROOT>/scripts/skill/plan.js" diff-material --before "<ITER_DIR>/plan-before.md" --after "<PLAN_PATH>" --prev-dir "<ITER_DIR>"
```

Set `materialChangeDetected` to its `material` value and keep its `dispatch`, `affectedLanes` and `review` for the next round (`review.lenses` are the lenses of a non-material round, and its `dispatch.lanes` are the lanes that round re-dispatches, R76); on a non-zero exit set `materialChangeDetected` to `true`, `affectedLanes` to `["*"]`, `dispatch.lanes` to every Step 3 lane and `dispatch.lenses` to `["all"]` when this iteration dispatched lens `all`, otherwise every `lensReviewers[]` entry (E9). The script fires on a task added or removed, a task's Files, Contract or Depends on changed, a Key Decision added, removed or changed (matched by its title or first words; changed means the same key with a different body, whitespace aside), an OpenSpec task mapping changed, or a Deviations row added or removed (R64's conservative superset). Wording, formatting and metadata-only fixes produce `material: false`. <!-- R64 -->

`affectedLanes` and `dispatch` already include the `rerun` entries: each lane or lens whose result in `<ITER_DIR>` held a blocking issue, and the guardrail-compliance lane when its result held any issue, so a result older than the fix is re-dispatched, not carried (R64, R67).

Re-dispatch the reviewer (back to Step 5 loop): the next critique round. On the fallback path, when `materialChangeDetected` is true, the merged dispatch of the fallback section activates — see "Material change detection and merged re-dispatch" in Step 5.

If this is the 3rd iteration, use AskUserQuestion to surface remaining issues instead of looping.
