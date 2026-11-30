# W-F5 Source Line Contract Implementation Plan

> ARCHIVED / IMPLEMENTED — PR #164, ad22369

**Commit:** `docs(W-F5): plan-sdlc - pin the plan Source line contract`
**Goal:**
- Pin, in the execute-plan-sdlc and plan-sdlc specs, that the plan header `**Source:**` line may hold extra tokens.
- Pin that downstream tools find the OpenSpec change as the first `openspec/changes/<name>/` token, with the trailing slash, anywhere in the line.
- Prove both with two exec cases on one multi-token Source line, and describe the contract in the plan format reference and the OpenSpec integration guide.
- No script change.
**Architecture:** Spec first: new ids execute-plan-sdlc R96 and plan-sdlc R78 (next free at HEAD 1ae4be5), each with an Acceptance line and an Issue trail row, plus byte copies under `site/src/content-source/`. One fixture plan with a multi-token Source line is added to the `project-execute-prepare-branch-type` fixture `setup.sh`; one exec case in `execute-prepare-exec.yaml` reads its `openspec.specsDir`, and one exec case in `plan-prepare-exec.yaml` runs `plan.js tier` on the same plan. Docs: one bullet in `plan-format-reference.md` "Stable fields" and one paragraph in `docs/openspec-integration.md`.
**Source:** docs/plans/programme.md#W-F5
**Verification:** `cd tests/promptfoo && npx --yes promptfoo@0.123.1 eval -c promptfooconfig-exec.yaml -j 1 --no-cache --filter-pattern "multi-token Source"` and `node plugins/sdlc-utilities/scripts/ci/validate-spec-shape.js --root . --strict`

---

## Context

**What problem does this change solve?**

- Every plan has a `**Source:**` header line. It names where the plan came from.
- Downstream tools rewrite this line. For example, lift-planning `add-plan` (the plan register command of the sibling plugin) writes its own text there. So the line can hold more than one token (a token is one word separated by spaces).
- Two scripts read the line to find an OpenSpec change (an OpenSpec change is a folder `openspec/changes/<name>/` with a proposal and delta specs).
- `scripts/skill/execute.js` `buildOpenspec` needs the trailing slash: it takes the first `openspec/changes/<name>/` token anywhere in the line.
- `scripts/lib/plan-critique.js` `planShape` is looser: any `openspec/changes/` text counts, with or without the slash.
- No spec says any of this. A later change to either matcher could break plans that `add-plan` rewrote, and no test would notice.

**What prompted this change now?**

- The owner accepted decision PD-13 on 2026-11-30 (`docs/plans/decisions.md`, "PD-13") and scheduled it as unit W-F5 with ticket TK-035.

**What does success look like?**

- The execute-plan-sdlc spec (R96) and the plan-sdlc spec (R78) state the contract (TK-035 A1).
- An exec case shows that a multi-token Source line gives the right `openspec.specsDir` (A2).
- An exec case shows that the same line routes plan-sdlc to the full review (A3).
- `plan-format-reference.md` and `docs/openspec-integration.md` describe the contract; no script changes (A4).

## Research Findings

All items re-verified at HEAD `1ae4be5`; every item still reproduces, none dropped.

- **Execute matcher.** `plugins/sdlc-utilities/scripts/skill/execute.js` lines 610–612:

  ```js
  function buildOpenspec(header, tasks, projectRoot) {
    const m = (header.source || '').match(/openspec\/changes\/([^/\s]+)\//);
    const specsDir = m ? `openspec/changes/${m[1]}/specs` : null;
  ```

  The regex is not anchored, so the token can stand anywhere. `<name>` holds no `/` and no whitespace, and the trailing `/` is required: `openspec/changes/decoy openspec/changes/demo/` gives `demo`.
- **Critique matcher.** `plugins/sdlc-utilities/scripts/lib/plan-critique.js` line 127 (inside `planShape`, line 120):

  ```js
      openspec: /openspec\/changes\//.test(extractField(text, 'Source') || '')
  ```

  `planShape` feeds the R73 tier check (`tierCheck`, line 152: an `openspec` breach) and the R36 review route (`reviewRoute`, line 138: fan-out). It is a superset of the execute matcher. Per PD-13 it stays as is.
- **Pins measured on base (declared pins, both green at `1ae4be5`).** In a scratch copy of `tests/promptfoo/fixtures-fs/project-execute-prepare-branch-type` (after its `setup.sh`), the plan `plan-openspec.md` with its Source line changed to `**Source:** docs/plans/programme.md#W-X openspec/changes/decoy openspec/changes/demo/ (rewritten by add-plan)` gave:
  - `execute.js --plan plan-openspec.md` → `openspec.specsDir` `openspec/changes/demo/specs`, `specFiles` `["openspec/changes/demo/specs/demo.md"]`, `errors` `[]`.
  - `plan.js tier --plan <that plan>` → `tier: "full"`, `breaches: [{ bound: "openspec", value: true, max: false }]`, `review.route: "fan-out"`.
  No test is Red on base: this wave pins behaviour that already holds.
- **Next free ids.** `docs/specs/execute-plan-sdlc.md` ends at R95 (line 212, W-F4); R96 and R97 are unused (`grep -n "R9[6-9]" docs/specs/execute-plan-sdlc.md` hits only the R95 text and a ship R98 reference). `docs/specs/plan-sdlc.md` ends at R77 (line 90); `grep -n "R78" docs/specs/plan-sdlc.md` has no hit. Neither id is in a Withdrawn list.
- **Spec anchors.** Execute: `### OpenSpec and report` (line 139) holds R22 (archive suggestion from the Source line) and R37/R38; P8 (line 262) describes `openspec` as "the change directory named by the plan's `**Source:**` (`openspec/changes/<name>/`)". Issue trail table ends at line 457 with the R95 row. Plan-sdlc: `### Plan document invariants` (line 256) holds R66 (Commit header) to R71; the Issue trail ends with the W-E7 row (last line of the file).
- **Existing exec cases.** `execute-prepare: (o)` (`tests/promptfoo/datasets/execute-prepare-exec.yaml` lines 412–420) reads `plan-openspec.md` with `**Source:** openspec/changes/demo/`. `plan-tier: (d)` (`tests/promptfoo/datasets/plan-prepare-exec.yaml` lines 551–558) reads `fixtures-fs/plan-tier/openspec.md` with `**Source:** openspec/changes/add-thing`. The fixture `setup.sh` writes `plan-openspec.md` with a heredoc at lines 56–87 and creates `openspec/changes/demo/specs/demo.md`.
- **Count checks over the two datasets.** `tests/promptfoo/scripts/check-spec-id-coverage.js` keeps a floor per dataset ("Growth never fails", header comment); new cases only grow it, so no baseline refresh. `git grep -n "plan-prepare-exec\|execute-prepare-exec" -- tests/promptfoo/scripts` hits only header comments of `run-plan-prepare-case.js` and `run-execute-prepare-case.js`, which count nothing. Case counts at base: `git grep -c "^- description:" tests/promptfoo/datasets/execute-prepare-exec.yaml` → 61, same for `plan-prepare-exec.yaml` → 111; each grows by 1.
- **Docs.** `plugins/sdlc-utilities/skills/plan-sdlc/plan-format-reference.md` lines 325–333 "Stable fields (downstream tools)" already say "`**Source:**` may be rewritten by downstream tools, such as lift-planning `add-plan`." It has no site copy. `docs/openspec-integration.md` line 115 says the plan's `**Source:**` header points to the OpenSpec change; its site copy `site/src/content-source/openspec-integration.md` is byte-identical at base (`cmp` exit 0), as are both spec site copies.
- **Other readers of the line.** `plugins/sdlc-utilities/skills/execute-plan-sdlc/openspec-tasks.md` line 59: "Extract the change name from the plan header's `**Source:**` field (the `openspec/changes/<name>/` path)." This prose rule (R22 archive suggestion) must name the same token rule. `git grep -n "openspec\\\\/changes\\\\/"` over `plugins/sdlc-utilities/scripts` and `hooks` finds only the two matchers above.
- **Copy rules.** `.sdlc/config.json` `plan.copyRules`: a changed `docs/specs/<skill>.md` requires its site copy, `docs/skills/<skill>.md`, `site/src/content-source/skills/<skill>.md`, `site/src/data/skills-meta.ts` and every `plugins/sdlc-utilities/skills/<skill>/*.md` companion in some task's Files; a changed `docs/<doc>.md` requires `site/src/content-source/<doc>.md`. Paths the task only reads carry the `check only, no change expected` mark, which the R73 tier check does not count (`plan-critique.js` line 117).
- **CHANGELOG.** `.sdlc/config.json` sets `version.changelog: true`; the ship version step writes the entry (as for W-F3 and W-F4). No task edits `CHANGELOG.md`.
- **Commands.** Exec targeted run: `cd tests/promptfoo && npx --yes promptfoo@0.123.1 eval -c promptfooconfig-exec.yaml -j 1 --no-cache --filter-pattern <pattern>`. Spec shape: `node plugins/sdlc-utilities/scripts/ci/validate-spec-shape.js --root . --strict`.

## Deviations & assumptions

| Item | asked | does | why |
|---|---|---|---|
| `openspec-tasks.md` line 59 | no | one phrase added: the change name is the first `openspec/changes/<name>/` token per R96 | the ticket names specs and docs only, but this skill prose reads the same line; leaving it vague would contradict R96 (cross-skill-consistency guardrail). Prose only, no script change |
| Shared fixture for A3 | no | the `plan-tier: (j)` case reads the plan that `setup.sh` of `project-execute-prepare-branch-type` writes, not a new file under `fixtures-fs/plan-tier/` | A3 asks for "the same line"; one fixture plan proves it literally and keeps the edited file count at 8 |
| Decoy token in the fixture line | no | the fixture Source line also holds `openspec/changes/decoy` without the trailing slash, before the real token | it pins the "with the trailing slash" half of the contract in the execute case |
| CHANGELOG entry | no | no task edits `CHANGELOG.md` | the ship version step writes it (`version.changelog: true`) |
| Commit type `docs` | no | the Commit header uses `docs(W-F5)` | the wave changes specs, docs and test cases only; the patch bump is passed to the ship version step as `--bump patch` |
| Spec appendix rows | no | each spec gets one Issue trail row naming W-F5, TK-035 and PD-13 | the spec template keeps tracking ids in the appendix only |

### Decisions taken without the owner

- Kept the `plan-critique.js` matcher as a documented superset (PD-13 says it may stay); R78 records it as accepted.
- Added the `openspec-tasks.md` phrase (see the first Deviations row).
- Used `docs` as the commit type (see the Deviations row).

## Key Decisions

- **Two spec ids, one contract.** R96 (execute-plan-sdlc) owns the exact rule, because `execute.js` is the strict reader. R78 (plan-sdlc) points to R96 and states why the critique matcher may be looser. The alternative, one id in one spec, would leave the other skill's spec silent about a line it reads.

- **Declared pins, not red tests.** Both matchers already behave as the contract says (measured on base). The new cases guard against a later change, so they are named declared pins. The alternative, changing code to make a test red first, is out of scope (PD-13: no code change).

- **One fixture plan for both cases.** The plan is written by the existing fixture `setup.sh`, which already creates the `openspec/changes/demo/specs/demo.md` file that the execute case needs. The `plan-tier: (j)` case points `project_root` at the same fixture. The alternative, a second fixture file under `fixtures-fs/plan-tier/`, would duplicate the line and could drift.

- **Decoy token in the line.** The line holds `openspec/changes/decoy` (no trailing slash) before `openspec/changes/demo/`. The execute case then proves the trailing slash matters. The critique matcher still counts it as OpenSpec work, which R78 records as the accepted superset.

## Contract Examples

Code-type example (column code; task 3 changes test data and an exec dataset):

```markdown
**Contract:**
- shape (code): new heredoc `plan-openspec-multi.md` in `setup.sh` after `plan-openspec.md`; new
  promptfoo case `execute-prepare: (o2) …` with a javascript assertion on `openspec.specsDir`.
- names: `plan-openspec-multi.md`, `execute-prepare: (o2)`, `plan-tier: (j)`.
- mirror: the `plan-openspec.md` heredoc in `setup.sh` lines 56–87; case `(o)` at
  `execute-prepare-exec.yaml` lines 412–420.
- decisions: one fixture plan for both cases (Key Decisions).
- sync: R96 and R78 Acceptance lines name the two case prefixes.
- example: `**Source:** docs/plans/programme.md#W-X openspec/changes/decoy openspec/changes/demo/ (rewritten by add-plan)` → `specsDir` `openspec/changes/demo/specs`.
```

Docs-type example (column docs; task 4):

```markdown
**Contract:**
- shape (docs): MODIFY `docs/openspec-integration.md`. After the sentence "Produces an implementation
  plan with the `**Source:**` header pointing to the OpenSpec change." add one paragraph on extra
  tokens and the first `openspec/changes/<name>/` token; cross-link execute-plan-sdlc R96.
- names: no new heading.
- mirror: the paragraph style of the Step 3 subsection, `docs/openspec-integration.md` lines 108–115.
- decisions: user-facing prose; names `add-plan` as the example rewriter.
- sync: `site/src/content-source/openspec-integration.md` byte copy via `cp`.
```

Openspec/spec-type example (column openspec; tasks 1 and 2):

```markdown
**Contract:**
- shape (openspec): ADD requirement `R96` to `docs/specs/execute-plan-sdlc.md` under
  `### OpenSpec and report`, after R38; MODIFY P8 to cite R96; ADD one Issue trail row; numbering
  continues from R95.
- names: `R96` (new), `P8` (modified).
- mirror: requirement-with-Acceptance style of R94/R95 at `docs/specs/execute-plan-sdlc.md:210-213`.
- decisions: numeric id, next free at HEAD.
- sync: `site/src/content-source/specs/execute-plan-sdlc.md` byte copy via `cp`.
- example: R96 reads "The plan header `**Source:**` line may hold more than one token …".
```

## Tasks

### Task 1: execute-plan-sdlc spec R96 and the openspec-tasks phrase
**Ticket:** TK-035 @0d9f63f7

**Complexity:** Standard
**Risk:** Low
**Depends on:** none
**Verify:** manual

**Files:**
- Modify: `docs/specs/execute-plan-sdlc.md` — add R96 after R38 in `### OpenSpec and report`; P8 cites R96; one Issue trail row
- Modify: `site/src/content-source/specs/execute-plan-sdlc.md` — byte copy via `cp`
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/openspec-tasks.md` — line 59 names the R96 token rule
- Modify: `docs/skills/execute-plan-sdlc.md` — check only, no change expected (line 382 says the Source header "points to an OpenSpec change path", still true)
- Modify: `site/src/content-source/skills/execute-plan-sdlc.md` — check only, no change expected
- Modify: `site/src/data/skills-meta.ts` — check only, no change expected (no flag or connection change)
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/classifying-and-waving-tasks.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/commit-waves.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/recovering-from-failures.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/spec-compliance-reviewer.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/state-format.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/execute-plan-sdlc/wave-runner-template.md` — check only, no change expected

**Notes:** The check-only entries satisfy `plan.copyRules` for the spec change; the worker reads each and changes it only if it states a Source rule that R96 contradicts. No grep hit at base says the Source line must hold only one token.

**Acceptance criteria:**
- [x] `docs/specs/execute-plan-sdlc.md` holds the R96 bullet below, verbatim, directly after the R38 bullet of `### OpenSpec and report` (before the R27 bullet), with its Acceptance line
- [x] P8 ends with the clause `; the change is found by R96`
- [x] The Issue trail table has the row `| R96 | plan Source line contract: extra tokens, first openspec/changes/<name>/ token with the trailing slash, W-F5 (TK-035, PD-13) |` after the R95 row
- [x] `openspec-tasks.md` step 1 of "Archive suggestion" reads as rendered below
- [x] `cmp docs/specs/execute-plan-sdlc.md site/src/content-source/specs/execute-plan-sdlc.md` exits 0
- [x] `node plugins/sdlc-utilities/scripts/ci/validate-spec-shape.js --root . --strict` exits 0

**Contract:**
- shape (openspec): ADD `R96` under `### OpenSpec and report` of `docs/specs/execute-plan-sdlc.md`, directly after the R38 bullet; MODIFY P8 (line 262) by one clause; ADD one Issue trail row after the R95 row (line 457). Numbering continues from R95; no id renumbered.
- names: `R96` (new), `P8` (modified); case prefixes `execute-prepare: (o)` and `execute-prepare: (o2)` (Task 3 adds `(o2)`).
- mirror: R94/R95 bullet plus indented `  - Acceptance:` line at `docs/specs/execute-plan-sdlc.md:210-213`; Issue trail row style of R95 at line 457.
- decisions: R96 owns the exact rule; plan-sdlc R78 (Task 2) points to it.
- sync: `site/src/content-source/specs/execute-plan-sdlc.md` byte copy (`cp docs/specs/execute-plan-sdlc.md site/src/content-source/specs/execute-plan-sdlc.md`); `openspec-tasks.md` line 59.
- example: the R96 text, verbatim:

```markdown
- R96 (Plan Source line): The plan header `**Source:**` line may hold more than one token, because downstream tools rewrite it (for example lift-planning `add-plan`). `scripts/skill/execute.js` takes the OpenSpec change from the first `openspec/changes/<name>/` token in the line, with the trailing slash, wherever the token stands; `<name>` holds no `/` and no whitespace. A token without the trailing slash (`openspec/changes/<name>`) names no change. The change gives `openspec.specsDir` `openspec/changes/<name>/specs` (P8), and it is the change the Step 9 archive suggestion names (R22). With no such token, `specsDir` is null. The plan-sdlc critique matcher is looser (plan-sdlc R78); it is a superset of this rule.
  - Acceptance: exec cases `execute-prepare: (o)` and `execute-prepare: (o2)` (a multi-token Source line, with an earlier `openspec/changes/` token that has no trailing slash, gives `openspec.specsDir` `openspec/changes/demo/specs`).
```

P8 before → after (end of the line):

```diff
-… and the tasks' `openspec-task` blocks (R37); empty values when the plan is not OpenSpec-sourced.
+… and the tasks' `openspec-task` blocks (R37); empty values when the plan is not OpenSpec-sourced; the change is found by R96.
```

`openspec-tasks.md` line 59 before → after:

```diff
-1. Extract the change name from the plan header's `**Source:**` field (the `openspec/changes/<name>/` path).
+1. Extract the change name from the plan header's `**Source:**` field: the first `openspec/changes/<name>/` token in the line, with the trailing slash (execute-plan-sdlc R96; the same change as `openspec.specsDir`, P8). The line may hold other tokens.
```

### Task 2: plan-sdlc spec R78
**Ticket:** TK-035 @0d9f63f7

**Complexity:** Standard
**Risk:** Low
**Depends on:** none
**Verify:** manual

**Files:**
- Modify: `docs/specs/plan-sdlc.md` — add R78 after R71 in `### Plan document invariants`; one Issue trail row
- Modify: `site/src/content-source/specs/plan-sdlc.md` — byte copy via `cp`
- Modify: `docs/skills/plan-sdlc.md` — check only, no change expected (line 408 describes the Source value plan-sdlc writes, still true)
- Modify: `site/src/content-source/skills/plan-sdlc.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/plan-sdlc/openspec-flow.md` — check only, no change expected (lines 51 and 108 set Source to `openspec/changes/<name>/`, the writer side)
- Modify: `plugins/sdlc-utilities/skills/plan-sdlc/plan-template-default.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/plan-sdlc/review-loop.md` — check only, no change expected
- Modify: `plugins/sdlc-utilities/skills/plan-sdlc/state-format.md` — check only, no change expected

**Notes:** `plan-format-reference.md`, `site/src/data/skills-meta.ts` and the plan-sdlc SKILL.md need no entry here: Task 4 edits the first, Task 1 lists the second, and the copy rules exclude SKILL.md (it matches the trigger glob). SKILL.md states no Source matching rule.

**Acceptance criteria:**
- [x] `docs/specs/plan-sdlc.md` holds the R78 bullet below, verbatim, directly after the R71 Acceptance line, with its Acceptance line
- [x] The Issue trail table ends with the row `| R78 | plan Source line contract: extra tokens, first openspec/changes/<name>/ token, critique matcher a superset, W-F5 (TK-035, PD-13) |`
- [x] `cmp docs/specs/plan-sdlc.md site/src/content-source/specs/plan-sdlc.md` exits 0
- [x] `node plugins/sdlc-utilities/scripts/ci/validate-spec-shape.js --root . --strict` exits 0

**Contract:**
- shape (openspec): ADD `R78` under `### Plan document invariants` of `docs/specs/plan-sdlc.md`, after the R71 bullet and its Acceptance line; ADD one Issue trail row as the last row. Numbering continues from R77; no id renumbered.
- names: `R78` (new); case prefixes `plan-tier: (d)` and `plan-tier: (j)` (Task 3 adds `(j)`).
- mirror: R71 bullet plus `  - Acceptance:` line at `docs/specs/plan-sdlc.md:315-316`; Issue trail row style of the W-E7 row (last line).
- decisions: the critique matcher stays a superset (PD-13); a false positive only costs the full review route.
- sync: `site/src/content-source/specs/plan-sdlc.md` byte copy (`cp docs/specs/plan-sdlc.md site/src/content-source/specs/plan-sdlc.md`).
- example: the R78 text, verbatim:

```markdown
- R78 (Plan Source line): The plan header `**Source:**` line may hold extra tokens beside the source path, because downstream tools rewrite it (for example lift-planning `add-plan`). When the plan comes from an OpenSpec change, plan-sdlc writes `openspec/changes/<name>/` with the trailing slash. Downstream tools find the change as the first `openspec/changes/<name>/` token, with the trailing slash, anywhere in the line (execute-plan-sdlc R96). The critique scripts are looser: `planShape` in `scripts/lib/plan-critique.js` counts the plan as OpenSpec work when the line holds `openspec/changes/` anywhere, with or without the trailing slash, which escalates the R73 tier check and selects the fan-out review route (R36). This superset is accepted: a false positive only costs the full review.
  - Acceptance: exec cases `plan-tier: (d)` and `plan-tier: (j)` (the multi-token Source line of the `execute-prepare: (o2)` fixture plan gives `tier: "full"` with an `openspec` breach and the fan-out route).
```

### Task 3: Exec cases for a multi-token Source line
**Ticket:** TK-035 @0d9f63f7

**Complexity:** Standard
**Risk:** Low
**Depends on:** none
**Verify:** tests

**Files:**
- Modify: `tests/promptfoo/fixtures-fs/project-execute-prepare-branch-type/setup.sh` — add the `plan-openspec-multi.md` heredoc after the `plan-openspec.md` heredoc
- Test: `tests/promptfoo/datasets/execute-prepare-exec.yaml` — add case `(o2)` after case `(o)`
- Test: `tests/promptfoo/datasets/plan-prepare-exec.yaml` — add case `plan-tier: (j)` after `plan-tier: (i)`

**Notes:** Both cases are declared pins: measured green at base `1ae4be5` (see Research Findings), because the matchers already follow the contract. The `plan-openspec-multi.md` file is generated by `setup.sh` in the per-case fixture copy, never committed, so it is not a Files entry. `check-spec-id-coverage.js` only floors counts; growth needs no `--update`.

**Acceptance criteria:**
- [x] `setup.sh` writes `plan-openspec-multi.md`, identical to `plan-openspec.md` except the H1 and the Source line shown below
- [x] `execute-prepare-exec.yaml` has the `(o2)` case below; `git grep -c "^- description:" tests/promptfoo/datasets/execute-prepare-exec.yaml` gives base + 1 (62 at base `1ae4be5`)
- [x] `plan-prepare-exec.yaml` has the `plan-tier: (j)` case below; `git grep -c "^- description:" tests/promptfoo/datasets/plan-prepare-exec.yaml` gives base + 1 (112 at base `1ae4be5`)
- [x] `cd tests/promptfoo && npx --yes promptfoo@0.123.1 eval -c promptfooconfig-exec.yaml -j 1 --no-cache --filter-pattern "multi-token Source"` passes both cases (2 of 2)
- [x] `cd tests/promptfoo && npx --yes promptfoo@0.123.1 eval -c promptfooconfig-exec.yaml -j 1 --no-cache --filter-pattern "execute-prepare: \(o\)|plan-tier: \(d\)"` still passes (2 of 2)
- [x] `node tests/promptfoo/scripts/check-spec-id-coverage.js` exits 0

**Contract:**
- shape (code): one heredoc block in `setup.sh` and two promptfoo cases with javascript assertions, rendered below.
- names: fixture file `plan-openspec-multi.md`; descriptions `execute-prepare: (o2) a multi-token Source line maps its OpenSpec change (R96)` and `plan-tier: (j) a multi-token Source line with an OpenSpec change fans out (R78)`.
- mirror: the `plan-openspec.md` heredoc in `setup.sh` lines 56–87; case `(o)` at `execute-prepare-exec.yaml` lines 412–420; case `plan-tier: (d)` at `plan-prepare-exec.yaml` lines 551–558.
- decisions: one fixture plan for both cases; the decoy token pins the trailing slash (Key Decisions).
- sync: R96 Acceptance names `execute-prepare: (o2)` (Task 1); R78 Acceptance names `plan-tier: (j)` (Task 2).

`setup.sh` addition (after the closing `EOF` of `plan-openspec.md`; the body after the header lines is a copy of `plan-openspec.md`, both tasks and the `**openspec-task:**` block included):

```bash
cat > plan-openspec-multi.md <<'EOF'
# Add demo spec from a rewritten Source line Implementation Plan

**Goal:** Fixture plan whose Source line holds extra tokens.
**Architecture:** Two independent source files.
**Source:** docs/plans/programme.md#W-X openspec/changes/decoy openspec/changes/demo/ (rewritten by add-plan)
**Verification:** npm test

---
…  (the rest copied from plan-openspec.md: ## Tasks, Task 1 with its openspec-task block, Task 2)
EOF
```

`execute-prepare-exec.yaml` case (after case `(o)`):

```yaml
- description: "execute-prepare: (o2) a multi-token Source line maps its OpenSpec change (R96)"
  vars:
    script_path: "repo://plugins/sdlc-utilities/scripts/skill/execute.js"
    script_args: "--plan plan-openspec-multi.md --project-root {{project_root}}"
    script_cwd: "{{project_root}}"
    project_root: "file://fixtures-fs/project-execute-prepare-branch-type"
  assert:
    - type: javascript
      value: "const o = JSON.parse(output); o.errors.length===0 && o.openspec.specsDir==='openspec/changes/demo/specs' && o.openspec.specFiles.join()==='openspec/changes/demo/specs/demo.md'"
```

`plan-prepare-exec.yaml` case (after `plan-tier: (i)`, before `plan-tier: (e)`):

```yaml
- description: "plan-tier: (j) a multi-token Source line with an OpenSpec change fans out (R78)"
  vars:
    script_path: "repo://plugins/sdlc-utilities/scripts/skill/plan.js"
    project_root: "file://fixtures-fs/project-execute-prepare-branch-type"
    script_args: "tier --plan {{project_root}}/plan-openspec-multi.md"
  assert:
    - type: javascript
      value: "const r = JSON.parse(output); r.tier === 'full' && r.openspec === true && JSON.stringify(r.breaches) === JSON.stringify([{ bound: 'openspec', value: true, max: false }]) && r.review.route === 'fan-out'"
```

### Task 4: Plan format reference and OpenSpec integration guide
**Ticket:** TK-035 @0d9f63f7

**Complexity:** Standard
**Risk:** Low
**Depends on:** none
**Verify:** manual

**Files:**
- Modify: `plugins/sdlc-utilities/skills/plan-sdlc/plan-format-reference.md` — one bullet in "Stable fields (downstream tools)" after the `add-plan` bullet
- Modify: `docs/openspec-integration.md` — one paragraph after the line-115 sentence of "Step 3"
- Modify: `site/src/content-source/openspec-integration.md` — byte copy via `cp`

**Notes:** `plan-format-reference.md` has no site copy (`ls site/src/content-source` holds no such file). `docs/openspec-sdlc-handover.md` line 68 ("When Source points to an OpenSpec change") stays true and is not edited, so its site copy is untouched. The existing `add-plan` bullet is kept word for word; no test asserts it (`git grep -n "rewritten by downstream"` hits only the reference itself and an archived plan).

**Acceptance criteria:**
- [x] `plan-format-reference.md` "Stable fields" holds the new bullet below, directly after the bullet "`**Source:**` may be rewritten by downstream tools, such as lift-planning `add-plan`."
- [x] `docs/openspec-integration.md` holds the new paragraph below, directly after the line "Produces an implementation plan with the `**Source:**` header pointing to the OpenSpec change."
- [x] `cmp docs/openspec-integration.md site/src/content-source/openspec-integration.md` exits 0
- [x] `git diff --stat -- plugins/sdlc-utilities/scripts` is empty (no script change)

**Contract:**
- shape (docs): MODIFY `plan-format-reference.md` (audience: plan authors and tool authors): one bullet in `## Stable fields (downstream tools)`. MODIFY `docs/openspec-integration.md` (audience: end users) under `### Step 3`: one paragraph; cross-link by id to execute-plan-sdlc R96.
- names: no new heading.
- mirror: the existing bullets at `plan-format-reference.md:329-332`; the paragraph style of `docs/openspec-integration.md:108-115`.
- decisions: name `add-plan` as the example rewriter; say the critique check is looser only in the reference (tool authors), not in the user guide.
- sync: `site/src/content-source/openspec-integration.md` byte copy (`cp docs/openspec-integration.md site/src/content-source/openspec-integration.md`).

New bullet in `plan-format-reference.md`:

```markdown
- The `**Source:**` line may hold extra tokens. An OpenSpec change is the first `openspec/changes/<name>/` token in the line, with the trailing slash, wherever it stands (execute-plan-sdlc R96, plan-sdlc R78); the plan-sdlc tier check is looser and counts any `openspec/changes/` text.
```

New paragraph in `docs/openspec-integration.md`:

```markdown
Other tools may add text to this line later; for example, lift-planning `add-plan` rewrites it. The skills still find the change: they take the first `openspec/changes/<name>/` token in the line, with the trailing slash, wherever it stands (execute-plan-sdlc R96). Keep the trailing slash when you edit the line by hand.
```

## Guardrail Compliance

| Guardrail | Severity | Status | Rationale |
|---|---|---|---|
| test-coverage-required | error | PASS | No source code changed; Task 3 adds the two exec cases (o2) and plan-tier (j) |
| no-ci-bypass | error | PASS | No step skips or disables CI |
| no-auto-eval | error | PASS | Only a targeted exec-only run with a filter pattern, no retry loop |
| skill-docs-required | error | PASS | No new SKILL.md is created |
| no-scope-creep | warning | PASS | The extra openspec-tasks.md phrase is justified in Deviations |
| single-responsibility-tasks | warning | PASS | Each task has one deliverable; Task 1's phrase is a minor, justified add-on |
| scripts-over-llm-logic | error | PASS | No script change and no new LLM logic; the contract is pinned by exec cases |
| yagni | warning | PASS | Only the contract and its pins are added; nothing speculative |
| cross-skill-consistency | error | PASS | R96 and R78 cross-reference each other and openspec-tasks.md is aligned |
| pr-link-github-issue | error | PASS | W-F5, TK-035 and PD-13 are internal ids, not GitHub issues |
| dry | warning | PASS | One shared fixture plan; the setup.sh body copy is a small accepted duplication |
| kiss | warning | PASS | Spec text, two exec cases and two docs paragraphs; no code |
| spec-first | error | PASS | Spec tasks 1 and 2 precede the doc and test work; no SKILL.md is changed |
| project-agnostic | error | PASS | Changes sit in plugin specs, docs and prose and apply to any consumer project |
| flag-coherence-cross-skill | error | PASS | No flags are introduced or consumed |
| no-opposite-logical-vectors | error | PASS | No SKILL.md gates are added |
| flag-resolution-single-source | warning | PASS | No flags are involved |
| state-premise | error | PASS | The Context section states the root problem: the Source-line contract is unspecified and unpinned |
| smallest-viable-cut | warning | PASS | The plan has 4 tasks and justifies the extras in Deviations and Key Decisions |
| failure-audience | warning | PASS | Names plans rewritten by add-plan breaking silently on a later matcher change |
| explicit-non-goals | warning | PASS | The exclusions are recorded in Deviations and Key Decisions: no matcher change, no CHANGELOG edit, no second fixture |
| ambiguity-stops-and-asks | error | PASS | The superset matcher choice and the shared fixture are recorded in Key Decisions |
| state-machine-idempotency | error | PASS | No migration, init or preflight logic is modified |
| agent-dispatch-script-driven | error | PASS | No agent dispatch is involved |
| flag-semantic-consistency-cross-skill | error | PASS | No new flags are added |
| workspace-mode-compatibility | error | PASS | No state, config or cwd logic is touched; the cases use a per-case fixture copy |
| prompt-cache-hit-ratio | warning | PASS | No volatile bytes are introduced into prompts |

## Suggested Review Dimensions

### CREATE: documentation-quality-review

**Why:** Tasks 1, 2 and 4 edit prose under docs/ and site/src/content-source/ (for example the new R96 and R78 requirements and the new paragraph in `docs/openspec-integration.md`), and no existing dimension covers the quality of those pages.

**Severity hint:** medium

**Triggers:** `site/**`, `docs/**`

**Action (dimension):** /setup-sdlc --dimensions — add `documentation-quality-review` with triggers `site/**`, `docs/**`

**Action (Copilot mirror, X1):** regenerate .github/instructions/documentation-quality-review.instructions.md per setup-sdlc/setup-dimensions.md Step 8 transform

## Final Shape

- The execute-plan-sdlc spec has R96 and the plan-sdlc spec has R78. Together they say:
  - the `**Source:**` line may hold extra tokens;
  - the OpenSpec change is the first `openspec/changes/<name>/` token, with the trailing slash, anywhere in the line;
  - the plan-sdlc critique matcher is a looser superset, and that is accepted.

- The execute skill's archive-suggestion prose names the same token rule.

- One fixture plan carries a rewritten Source line with a decoy token. Two exec cases read it: execute finds `openspec/changes/demo/specs`, and the plan tier check escalates to the full review with fan-out.

- The plan format reference and the OpenSpec integration guide describe the contract. Every edited doc and spec has a byte-identical site copy.

- No script under `plugins/sdlc-utilities/scripts` changed. The ship version step bumps the patch version and writes the CHANGELOG entry.

## Verification Scorecard

Not applicable — lightweight plan

## OpenSpec Appendix

Not applicable — no OpenSpec change
