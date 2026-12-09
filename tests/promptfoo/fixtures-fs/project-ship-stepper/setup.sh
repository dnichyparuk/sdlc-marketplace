#!/bin/bash
# Fixture for the ship.js step emitter (P-STEP-1..4, P-TRANS-1), driven by
# tests/promptfoo/scripts/run-ship-stepper.js. The wrapper copies one seed
# ledger into .sdlc/execution/ as ship-<branch slug>-20261019T120000Z.json
# (the name findStateFile/detectResumeState match) before calling ship.js.
# No .sdlc/.gitignore here (reading 5).
set -e
# Fixture guard (#9161): never git init/config inside an existing work tree.
if git rev-parse --show-toplevel >/dev/null 2>&1; then echo "refusing: inside a git work tree" >&2; exit 1; fi
git init -q -b main
git config user.email "test@test.com"
git config user.name "Test"
git config commit.gpgsign false

cat > plan.md <<'EOF'
# Add widget support

## Tasks

### Task 1: Add the widget module

### Task 2: Wire the widget into the CLI
EOF

# A plan without any "### Task N:" heading (case y, R-SHIPTODOS-FAILLOUD).
cat > plan-notasks.md <<'EOF'
# Add widget support

## Tasks

- Add the widget module
EOF

mkdir -p seed results .sdlc/execution

# Frozen flags shared by the seeds below (keys of ledger.flags after init, L7).
FROZEN_COMMON=$(cat <<EOF
"bump": "patch", "draft": false, "resume": false, "openspecChange": null,
    "reviewThreshold": "high",
    "verifyPipelineTimeout": 1800, "verifyPipelineInterval": 30, "verifyPipelineMaxIterations": 3,
    "awaitRemoteReviewTimeout": 1800, "awaitRemoteReviewInterval": 30, "awaitRemoteReviewers": ["copilot"],
    "executeWaveTimeout": 900, "executeWaveInterval": 60, "executeCommitWaves": false,
    "planFile": "$PWD/plan.md",
    "openspecContext": { "branchMatch": null, "isAlreadyArchived": false, "tasksDone": null, "tasksTotal": null },
    "sources": { "steps": "cli", "auto": "default", "rebase": "default", "workspace": "derived" }
EOF
)

# Full-pipeline ledger in workspace=continue: execute, commit, review, version, pr, learnings-commit.
frozen_ledger() {
  local dry="$1" exec_status="$2" commit_status="$3"
  cat <<EOF
{
  "version": 1,
  "startedAt": "2026-10-19T12:00:00.000Z",
  "branch": "feat/ship",
  "worktree": "$PWD",
  "sessionId": null,
  "flags": {
    "auto": false, "dryRun": $dry, "hasPlan": true, "workspace": "continue", "rebase": "skip",
    "steps": ["execute", "commit", "review", "version", "pr", "learnings-commit"],
    $FROZEN_COMMON
  },
  "steps": [
    { "name": "execute", "status": "$exec_status" },
    { "name": "commit", "status": "$commit_status" },
    { "name": "review", "status": "pending" },
    { "name": "received-review", "status": "pending", "condition": "if critical/high findings" },
    { "name": "commit-fixes", "status": "pending", "condition": "if received-review made changes" },
    { "name": "version", "status": "pending" },
    { "name": "verify-openspec", "status": "skipped", "reason": "not in steps[]" },
    { "name": "archive-openspec", "status": "skipped", "reason": "not in steps[]" },
    { "name": "pr", "status": "pending" },
    { "name": "verify-pipeline", "status": "skipped", "reason": "not in steps[]" },
    { "name": "await-remote-review", "status": "skipped", "reason": "not in steps[]" },
    { "name": "learnings-commit", "status": "pending" }
  ],
  "decisions": [],
  "deferredFindings": [],
  "history": [],
  "currentStep": "confirm_pipeline"
}
EOF
}

frozen_ledger false pending pending > seed/ledger-frozen.json
frozen_ledger true pending pending > seed/ledger-frozen-dryrun.json
frozen_ledger false completed completed > seed/ledger-frozen-resumed.json
frozen_ledger false in_progress pending > seed/ledger-frozen-exec.json
# execute in_progress after a pending question from dispatch_execute (cases eh1-eh7).
frozen_ledger false in_progress pending | node -e 'let s="";process.stdin.on("data",d=>s+=d).on("end",()=>{const j=JSON.parse(s);j.history=[{step:"dispatch_execute",result:"failed",data:{summary:"stopped before a high-risk wave",pendingQuestion:{prompt:"Wave 1 contains high-risk task(s): Task 2. Approve execution?",options:["yes","skip","cancel"]}},timestamp:"2026-10-19T12:00:00.000Z"}];process.stdout.write(JSON.stringify(j,null,2))})' > seed/ledger-frozen-pending.json

# Execute state files (cases t-v): the wrapper copies seed/execute-<name>.json to
# .sdlc/execution/execute-feat-ship-20261019T120000Z.json, where
# readState('execute', ...) and `state/execute.js verify-completeness` find it.
execute_state() {
  local planned="$1" tasks="$2"
  cat <<EOF
{
  "version": 1,
  "branch": "feat/ship",
  ${planned}
  "waves": [ { "wave": 1, "tasks": [ ${tasks} ] } ]
}
EOF
}
DONE1='{ "id": "1", "status": "completed" }'
DONE2='{ "id": "2", "status": "completed" }'
execute_state '"plannedTaskIds": ["1", "2"],' "$DONE1, $DONE2" > seed/execute-complete.json
execute_state '"plannedTaskIds": ["1", "2"],' "$DONE1" > seed/execute-missing.json
execute_state '' "$DONE1, $DONE2" > seed/execute-noplanned.json
# R93: a wave still in flight when execute handed back.
cat > seed/execute-midwave.json <<'EOF'
{ "version": 1, "branch": "feat/ship", "plannedTaskIds": ["1", "2"], "waves": [ { "number": 1, "status": "completed", "tasks": [ { "id": "1", "status": "completed" } ] }, { "number": 2, "status": "in_progress", "tasks": [] } ] }
EOF

# workspace=branch ledger on main (case n): commit and review only, so the first
# dispatch after branch_prepare carries --expected-branch.
cat > seed/ledger-frozen-branch.json <<EOF
{
  "version": 1,
  "startedAt": "2026-10-19T12:00:00.000Z",
  "branch": "main",
  "worktree": "$PWD",
  "sessionId": null,
  "flags": {
    "auto": false, "dryRun": false, "hasPlan": false, "workspace": "branch", "rebase": "skip",
    "steps": ["commit", "review"],
    $FROZEN_COMMON
  },
  "steps": [
    { "name": "execute", "status": "skipped", "reason": "no plan (--has-plan not set)" },
    { "name": "commit", "status": "pending" },
    { "name": "review", "status": "pending" },
    { "name": "received-review", "status": "pending", "condition": "if critical/high findings" },
    { "name": "commit-fixes", "status": "pending", "condition": "if received-review made changes" },
    { "name": "version", "status": "skipped", "reason": "not in steps[]" },
    { "name": "verify-openspec", "status": "skipped", "reason": "not in steps[]" },
    { "name": "archive-openspec", "status": "skipped", "reason": "not in steps[]" },
    { "name": "pr", "status": "skipped", "reason": "not in steps[]" },
    { "name": "verify-pipeline", "status": "skipped", "reason": "not in steps[]" },
    { "name": "await-remote-review", "status": "skipped", "reason": "not in steps[]" },
    { "name": "learnings-commit", "status": "skipped", "reason": "not in steps[]" }
  ],
  "decisions": [],
  "deferredFindings": [],
  "history": [],
  "currentStep": "confirm_pipeline"
}
EOF

# Legacy ledger (pre-stepper init seed): no planFile/openspecContext/sources, no history.
cat > seed/ledger-legacy.json <<EOF
{
  "version": 1,
  "startedAt": "2026-10-19T12:00:00.000Z",
  "branch": "feat/ship",
  "worktree": "$PWD",
  "sessionId": null,
  "flags": { "auto": false, "dryRun": false, "steps": ["execute", "commit", "review", "pr"] },
  "steps": [
    { "name": "execute", "status": "pending" },
    { "name": "commit", "status": "pending" },
    { "name": "review", "status": "pending" },
    { "name": "received-review", "status": "pending", "condition": "if critical/high findings" },
    { "name": "commit-fixes", "status": "pending", "condition": "if received-review made changes" },
    { "name": "version", "status": "pending" },
    { "name": "pr", "status": "pending" }
  ],
  "decisions": [],
  "deferredFindings": []
}
EOF

# Step results (the --result-file payloads the LLM writes).
echo '{"success":true,"output":{"answer":"yes","summary":"confirmed"}}' > results/yes.json
echo '{"success":true,"output":{"answer":"edit","summary":"edit requested"}}' > results/edit.json
echo '{"success":true,"output":{"answer":"cancel","summary":"cancelled"}}' > results/cancel.json
echo '{"success":true,"output":{"answer":"skip","summary":"skip"}}' > results/skip.json
echo '{"success":true,"output":{"answer":"balanced","summary":"balanced"}}' > results/tier-balanced.json
echo '{"success":true,"output":{"answer":"fast","summary":"fast"}}' > results/tier-bad.json
echo '{"success":true,"output":{"answer":"resume","summary":"resume"}}' > results/resume.json
echo '{"success":true,"output":{"answer":"restart","summary":"restart"}}' > results/restart.json
echo '{"success":false,"output":{"summary":"scope check failed","pendingQuestion":{"prompt":"{\"ok\":false,\"outOfScope\":[\"out.txt\"]} Revert or keep the listed changes?","options":["keep","revert"]}}}' > results/received-review-scope.json
echo '{"success":false,"output":{"summary":"scope check failed","pendingQuestion":{"prompt":"{\"ok\":false,\"outOfScope\":[\"(g)/out.txt\"]} Revert or keep the listed changes?","options":["keep","revert"]}}}' > results/received-review-scope-punct.json
# Open decisions (received-review R35): with success true (R100) and false (R82).
echo '{"success":true,"output":{"summary":"fixed 2 items, 1 open decision","pendingQuestion":{"prompt":"Open decisions: F3 (cache key format). Fix them, or defer them to a follow-up?","options":["fix","defer"]}}}' > results/received-review-open.json
echo '{"success":false,"output":{"summary":"fixed 2 items, 1 open decision","pendingQuestion":{"prompt":"Open decisions: F3 (cache key format). Fix them, or defer them to a follow-up?","options":["fix","defer"]}}}' > results/received-review-open-fail.json
echo '{"success":true,"output":{"summary":"ok","usage":{"inputTokens":10,"outputTokens":5,"model":"haiku"}}}' > results/generic-ok.json
# R106: received-review reports its fixed/declined/deferred counts.
echo '{"success":true,"output":{"summary":"fixed 2, declined 1","artifacts":{"fixed":2,"declined":1,"deferred":0},"usage":{"inputTokens":10,"outputTokens":5,"model":"haiku"}}}' > results/received-review-counts.json
echo '{"success":true,"output":{"summary":"branch created","artifacts":{"branch":"feat/add-widget-support"}}}' > results/branch-prepare-ok.json
echo '{"success":true,"output":{"summary":"committed abc1234","usage":{"inputTokens":120,"outputTokens":40,"model":"sonnet"}}}' > results/commit-ok.json
echo '{"success":false,"output":{"summary":"pre-commit hook failed"}}' > results/commit-fail.json
echo '{"success":true,"output":{"summary":"released v9.9.9","artifacts":{"tag":"v9.9.9"}}}' > results/version-tag-missing.json
echo '{"success":true,"output":{"summary":"committed deadbeef","artifacts":{"commit":"deadbeef"}}}' > results/commit-wrong-sha.json
echo '{"success":true,"output":{"summary":"PR opened","artifacts":{"prUrl":"https://example/pr/1"}}}' > results/pr-ok.json
echo '{"success":true,"output":{"summary":"pipeline cleaned up"}}' > results/cleanup-ok.json
echo '{"success":true,"output":{"summary":"2 tasks done","usage":{"inputTokens":900,"outputTokens":300,"model":"opus"}}}' > results/execute-ok.json
# Pending questions and their answers (cases pq1-pq6, eh1-eh7).
echo '{"success":false,"output":{"summary":"stopped before a high-risk wave","pendingQuestion":{"prompt":"Wave 1 contains high-risk task(s): Task 2. Approve execution?","options":["yes","skip","cancel"]}}}' > results/execute-pending-highrisk.json
echo '{"success":false,"output":{"summary":"guardrail violation","pendingQuestion":{"prompt":"Wave 2 would violate guardrail no-scope-creep. Override?","options":["override","harden","cancel"]}}}' > results/execute-pending-guardrail.json
echo '{"success":false,"output":{"summary":"needs approval","pendingQuestion":{"prompt":"Approve the commit message?","options":["approve","edit","cancel"]}}}' > results/commit-pending.json
echo '{"success":true,"output":{"answer":"yes — approve this and all remaining high-risk tasks in this run","summary":"approved"}}' > results/gate-yes.json
echo '{"success":true,"output":{"answer":"stop — continue in execute-plan-sdlc directly","summary":"stop"}}' > results/gate-stop.json
# Review fixes (ruling w2-declines): free text is never approval; a pending question may carry no options.
echo '{"success":true,"output":{"answer":"yes, but only task 3","summary":"free text"}}' > results/gate-freetext.json
echo '{"success":false,"output":{"summary":"stopped before a high-risk wave","pendingQuestion":{"prompt":"Wave 1 contains high-risk task(s): Task 2. Approve execution?","options":[]}}}' > results/execute-pending-noopts.json
echo '{"success":true,"output":{"answer":"finished","summary":"finished"}}' > results/handoff-finished.json
echo '{"success":true,"output":{"answer":"not finished","summary":"not finished"}}' > results/handoff-not-finished.json

# Review verdicts: one file per R6 threshold-table row (`threshold` is read by the
# wrapper and written into the seeded ledger's flags.reviewThreshold), plus
# below-threshold and unparseable verdicts.
echo '{"threshold":"critical","success":true,"output":{"summary":"reviewed","artifacts":{"verdict":"CHANGES REQUESTED (1 critical)"}}}' > results/review-critical.json
echo '{"threshold":"high","success":true,"output":{"summary":"reviewed","artifacts":{"verdict":"CHANGES REQUESTED (0 critical, 2 high)"}}}' > results/review-high.json
echo '{"threshold":"medium","success":true,"output":{"summary":"reviewed","artifacts":{"verdict":"CHANGES REQUESTED (1 medium)"}}}' > results/review-medium.json
echo '{"threshold":"low","success":true,"output":{"summary":"reviewed","artifacts":{"verdict":"APPROVED WITH NOTES (3 low)"}}}' > results/review-low.json
echo '{"success":true,"output":{"summary":"reviewed","artifacts":{"verdict":"APPROVED"}}}' > results/review-approved.json
echo '{"success":true,"output":{"summary":"reviewed","artifacts":{"verdict":"APPROVED WITH NOTES (2 medium)"}}}' > results/review-approved-notes.json
echo '{"success":true,"output":{"summary":"reviewed","artifacts":{"verdict":"looks fine to me"}}}' > results/review-unparseable.json

git add -A
git commit -q -m "chore: initial"
git checkout -q -b feat/ship
