# commit-sdlc: commit body claims changes that the staged diff does not contain

Plugin defect (lean ledger F-202, wave lean-w58). The commit body that commit-sdlc wrote for ccedb14 (`fix(W-F4): execute-plan-sdlc - worker quiescence and stale hand-backs`) says that execute-plan-sdlc and the wave-runner now ignore hand-backs for waves or tasks already recorded as complete, partial, failed or done, and that spec R91 was changed. The diff of ccedb14 has no wave-runner file and no R91 edit (`git show --stat ccedb14`).

Expected: the body describes only the staged diff. The message draft is built from the plan and the conversation context rather than from the staged files.

Proposal: have the commit orchestrator draw every claim of the body from the staged diff (file list and hunks) and drop any claim that no staged hunk supports; add an exec case with a plan that names more files than the diff holds.
