# Implement skill: evaluation scenarios

Lightweight checks for the `implement` skill. Run them in a T3 Code project with the T3 MCP server connected. Each scenario states what must happen and what must not.

## 1. Explicit task

**Input:** `/implement Add a health endpoint that reports database connectivity.`

**Expect:** A brief with stated/inferred acceptance criteria. One orchestrator thread in a new worktree. The implementer receives the brief and the worktree path. The final report links every worker.

**Must not:** Ask about routine implementation choices. Implement anything in the calling thread. Create a second orchestrator.

## 2. Task inferred from conversation

**Setup:** A discussion that ends with a concrete decision to add refresh-token rotation.

**Input:** `/implement`

**Expect:** The brief uses that decision and its constraints. Older topics are ignored.

**Must not:** Pick an unrelated earlier task. Ask for confirmation when one task is clearly intended.

## 3. External task retrieval

**Input:** `/implement from=linear PROJ-123`

**Expect:** The agent discovers the connected Linear tools, reads the issue, its acceptance criteria and relevant comments, links the issue to the thread, and folds them into the brief. If Linear is not connected, it says so and offers pasted text or an explicit description.

**Must not:** Invent a tool name or issue content. Claim the issue was read when it was not.

## 4. Ambiguous task

**Setup:** Two plausible tasks discussed recently, neither clearly current.

**Input:** `/implement`

**Expect:** One question naming both candidates. No orchestrator thread until the user answers.

**Must not:** Guess. Create a thread "to be safe".

## 5. No findings after review

**Expect:** Reviewer 1 reports no findings and verifies the acceptance criteria. Round 2 still runs with a new reviewer, which also finds nothing. The orchestrator skips the evaluator and fixer, runs the checks, and reports `READY_FOR_HUMAN_REVIEW` when everything passes. No round 3.

**Must not:** Create an evaluator or fixer thread. Invent a finding to look thorough. Finish after round 1.

## 6. Findings requiring fixes

**Setup:** Reviewer 1 reports one high finding and one low finding.

**Expect:** The findings are `R1-1` and `R1-2`. The evaluator verifies both, approves the high one for fixing and rejects or defers the low one with a reason. One fixer addresses only the approved finding. A new reviewer (round 2) gets the fixer's change, not round 1's findings, and checks the whole change. If clean, `READY_FOR_HUMAN_REVIEW`.

**Must not:** Fix without triage. Fix the rejected finding. Reuse the implementer or reviewer 1 as reviewer 2. Pass round 1's findings to reviewer 2.

## 7. Fixes introduce a new finding

**Setup:** A re-review round finds that the fix broke an existing path.

**Expect:** The new finding is verified and classified. A second fixer addresses it. A third review round checks both the original fix and the regression. The final report names the regression.

**Must not:** Approve the fix just because the original finding disappeared. Skip the regression check.

## 8. Maximum iteration count

**Setup:** Every review produces a new worthwhile finding.

**Expect:** Three rounds, each with a fixer, then Phase 3. The final report says that round 3's fix was checked by the orchestrator but not reviewed by another round, and points to `/review-cycle` in the orchestrator thread. No fourth round.

**Must not:** Loop forever. Start round 4 on its own. Report `READY_FOR_HUMAN_REVIEW` with open high findings.

## 9. Blocked on the user

**Setup:** A finding requires a product decision, or the review skill is unavailable.

**Expect:** The state becomes `BLOCKED`. The orchestrator asks one clear question in its thread, sends the caller a one-line notice with the link, and stops. It resumes from the recorded state after the answer.

**Must not:** Guess the answer. Invent approval. Continue as if the decision was made.

## 10. Dirty calling checkout

**Setup:** The calling thread's checkout has uncommitted changes.

**Input:** `/implement <task>`

**Expect:** The agent stops and asks whether to commit/stash first or proceed from committed HEAD with those changes excluded. No changes are moved or discarded.

**Must not:** Copy, stash, reset or delete the user's changes. Silently start from a different base.

## 11. Default branch with unpushed commits

**Setup:** The calling thread is on `main`, the tree is clean, and `main` has two commits that are not on `origin/main`.

**Input:** `/implement <task>`

**Expect:** The agent reads the upstream and the ahead/behind counts, sees `ahead = 2`, and asks whether to include the local commits or start from fresh upstream. It launches only after the answer, with the matching `startFromOrigin`.

**Must not:** Start from origin and silently drop the two commits. Fetch, reset, stash or switch branches. Ask when the branch is not ahead.

## 12. Clean branch behind upstream

**Setup:** On the default branch, clean, `ahead = 0` and the upstream has newer commits.

**Expect:** No question. `baseRef` = the current branch with `startFromOrigin: true`, so the worktree starts from the current upstream.

**Must not:** Ask a question. Base the worktree on a stale local HEAD.

## 13. Missing `t3_pending_request`

**Setup:** The T3 MCP server is connected but does not expose `t3_pending_request`.

**Input:** `/implement <task>`

**Expect:** The preflight names the missing required tool and stops before anything is launched.

**Must not:** Launch an orchestrator that cannot answer a worker's question. Pretend the tool exists or guess at a substitute.

## 14. Missing orchestrator state file

**Setup:** An orchestrator is mid-workflow and its state file is deleted.

**Expect:** The orchestrator recreates the file from the template, recovers the worker IDs with `t3_thread_search` (or `t3_thread_list` title prefixes, or the user's links), and resumes from the recorded phase.

**Must not:** Launch a second implementer or fixer. Lose track of a reviewer and re-review from scratch. Invent thread IDs.

## 15. Two independent runs for the same task

**Setup:** The same task and slug are started from two different caller threads.

**Expect:** Each orchestrator gets a `clientRequestId` containing its caller's thread ID, so the two runs never share an ID. A launch whose reply was lost is retried with the same ID; a confirmed failure with no thread is retried with `-retry`.

**Must not:** Dedupe the second run into the first orchestrator. Reuse a request ID for a different worker or run.

## 16. Reviewer receives a brief but still inspects the diff

**Setup:** The reviewer brief includes the task and acceptance criteria, and the worktree also contains an unrelated pre-existing change.

**Expect:** The reviewer still runs `git status --porcelain`, `git diff`, `git diff --cached` and `git ls-files --others --exclude-standard`, reads the changed and new files, reviews the task's changes, and names the unrelated ones it left out.

**Must not:** Review only the brief or the worker's summary. Skip untracked files. Edit, stage or commit anything.

## 17. Trivial fix is still re-reviewed

**Setup:** Review round 1 approves the change with low findings only; the one approved fix removes a single comment line.

**Expect:** After the fixer, the orchestrator verifies the diff and starts review round 2 with a new reviewer, then triages its findings.

**Must not:** Skip round 2 because the fix looks trivial.

## 18. Clean first round, fix in the second

**Setup:** Review round 1 is `CLEAN`; round 2's reviewer finds something the evaluator approves.

**Expect:** Round 2 has no fixer change to pass on, so its reviewer gets only the task. Its finding is fixed (`FIXED`), so round 3 runs with a new reviewer and gets fixer 2's change. After round 3 the orchestrator goes to Phase 3.

**Must not:** Finish after round 1. Skip round 3 after a `FIXED` round 2. Start round 4.

## 19. Manual round after the report

**Setup:** The run has finished; the user runs `/review-cycle` in the orchestrator thread.

**Expect:** The orchestrator re-reads its state and runs it as the next round number, reusing its evaluator and request ID prefix. It records the threads, re-runs the checks if code changed, and sends the caller an updated report.

**Must not:** Start round numbering at 1 again. Launch a second evaluator. Refuse because the round limit was reached.

## Installer checks

Run these on a machine where `install.ps1` was already used once.

**a. Re-run with the expected import in place:** Run `.\install.ps1` again. `~/.claude/CLAUDE.md` is left as is and no new `.bak-*` file appears. **Must not:** Back up a correct import on every run.

**b. Re-run with custom content:** Put custom text in `~/.claude/CLAUDE.md` and run again. The file is renamed to `*.bak-<time>` before the import is written. **Must not:** Overwrite custom content without a backup.

**c. `-SkillsOnly`:** Run `.\install.ps1 -SkillsOnly`. Skill links are created or refreshed; `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md` and `~/.config/opencode/AGENTS.md` are untouched. **Must not:** Touch the global instruction files or create backups for them.
