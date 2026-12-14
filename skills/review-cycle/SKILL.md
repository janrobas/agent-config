---
name: review-cycle
description: One review cycle on changes that already exist, without implementing anything - a read-only review in a separate T3 Code thread, worth-it triage of its findings, the approved fixes in one fixer thread, then a check of the fixer's diff. Use when the user invokes /review-cycle or asks for review + worth-it + fix in one go; the implement orchestrator runs it for every review round. Works only in T3 Code.
---

# One review cycle: review, triage, fix

One cycle on changes that already exist: one reviewer, worth-it triage, one fixer for the approved findings, and your own check of the fix. You coordinate; the worker threads read and write the code. Never implement the task yourself, never commit.

## Inputs

From the user (all optional):

- Text after `/review-cycle`: what the changes are meant to do (task, ticket, acceptance criteria). Without it, use the most recent task in this conversation. If there is none, the reviewer judges the changes on its own (from the diff, the branch name and the commit messages); say so in its brief.
- `base=<ref>`: also review the commits on this branch since `<ref>` (e.g. `base=master`). Without it, the base is chosen in "Before you start".
- `no-fix`: stop after triage (review and worth-it only).

From the implement orchestrator, which runs this skill for every round: the task brief, its worktree, the round number `n`, the title, a request ID prefix, the evaluator thread to reuse, and for `n > 1` what the previous round's fixer changed. It never passes `base`: its review covers only the uncommitted working tree, because the worktree's branch can carry earlier commits that are not part of the task. Its contract overrides the parts it names.

When the user runs `/review-cycle` in an implement ORCHESTRATOR thread, it is one more round of that run: follow the contract's "Manual review rounds" section. If the contract is no longer in the conversation, re-read it from the implement skill's `references/orchestrator.md` (`~/.claude/skills/implement/`, `~/.agents/skills/implement/`, or the `agent-config` repo).

## Before you start

1. Load the tools with ToolSearch: `select:mcp__t3-code__t3_thread_launch,mcp__t3-code__t3_thread_wait,mcp__t3-code__t3_thread_read,mcp__t3-code__t3_thread_send,mcp__t3-code__t3_thread_list,mcp__t3-code__t3_pending_request,mcp__t3-code__t3_worktree_status,mcp__t3-code__t3_environment_read`. If one is missing, name it and stop. `t3_pending_request` is required: without it a worker that asks a question stalls forever.
2. Check that the skills `review-changes`, `worth-it` and `fix-in-thread` exist (the client's skill list, `~/.claude/skills/<name>/SKILL.md` or `~/.agents/skills/<name>/SKILL.md`). If one is missing, name it and stop.
3. Workspace: call `t3_worktree_status`. If `worktreePath` is set, every worker gets `workspaceStrategy: { type: "existing_worktree", worktreePath: "<worktreePath>" }`. Otherwise omit `workspaceStrategy`, so the worker uses the project root, which is this checkout. Below, the workspace is `worktreePath` or `projectWorkspaceRoot`.
4. Choose the base, unless the user gave `base` or the implement orchestrator is the caller. In the workspace find the default branch (`git symbolic-ref --short refs/remotes/origin/HEAD`, else `origin/main` or `origin/master`, whichever exists, else local `main` or `master`). If the current branch is not the default branch and `git rev-list --count <default>..HEAD` is above 0, set `base` to `git merge-base <default> HEAD`, so the review covers the whole branch. Otherwise there is no base and only the working tree is reviewed. Tell the user in one line what will be reviewed (e.g. `5 commits since origin/main + uncommitted changes`, or `uncommitted changes only`).
5. In the workspace run `git status --porcelain` (with `base`, also `git diff --stat <base>...HEAD`). If there is nothing to review, stop and report only what you checked, without explaining the branch's history: `Nothing to review: branch <branch> has no commits since <default> and no uncommitted changes.` (or `no uncommitted changes` when there is no base). Then add: `If this work was done with /implement, run /review-cycle in its orchestrator thread, or check out its implement/... branch.` Do not look for other branches yourself.
6. Names and IDs:
   - Caller: `currentThreadId` from `t3_thread_list`; `environmentId` from `t3_environment_read`. Pass `delegatedFrom: { environmentId, threadId, title }` on every launch.
   - Title: `<ticket or branch>: <short summary>`.
   - Round `n`: 1, or the next number if this conversation already ran a cycle.
   - Request ID prefix: `review-cycle-<caller-thread-id>-<n>`. Launches use `<prefix>-review`, `<prefix>-evaluate` and `<prefix>-fix`. A launch whose reply was lost is retried with the same ID; only a confirmed failure with no thread gets `-retry`.

## Waiting and questions

- Wait with `t3_thread_wait` (omit `runId`). On timeout, call it again; if it returns `next`, follow it. Do not poll in other ways.
- A `waiting` status means a pending question or approval. List and read it with `t3_pending_request`. Answer routine questions from the brief; ask the user anything that changes behavior, scope or risk. `t3_pending_request` cannot approve a permission request: tell the user to approve it in that thread, with its link.

## 1. Review

Launch one read-only reviewer in a new thread. Every round gets a fresh reviewer, so it does not anchor on an earlier review: it never sees earlier findings or any author's self-assessment.

- `title`: `REVIEW <n> - <title>`
- `interactionMode`: `"plan"` when the provider supports it. If the review cannot complete in plan mode, relaunch it without and repeat the read-only rule.
- `message`:
  - `Load and follow the review-changes skill (invoke /review-changes if your client supports slash commands).`
  - the task and acceptance criteria (or that there are none and the reviewer judges the changes on its own),
  - `Review the actual working tree in <workspace>, including unstaged, staged and untracked files.` With `base`: `Also review the commits since <base> (git diff <base>...HEAD).` `Do not rely on any summary.`
  - `You are read-only. Do not edit, stage, commit, revert or delete anything. Do not fix.`
  - `Look for bugs, security problems, regressions and missing functionality. Report genuine defects, not stylistic preferences.`
  - `Report every finding with severity, file:line, evidence, the realistic path, and why it matters. Mark each acceptance criterion met, not met or not verifiable.`
  - for `n > 1`, when the previous round fixed something: what the fixer changed (files and a short description per fix), and `Review the whole change, and check that these fixes are correct and introduced no new problems.` Do not pass the previous findings, deferred or rejected ones included.

Tell the user in one line that the reviewer is running, with its link. Wait and read the final review. If the thread failed, read the error and retry once (`-retry`). If it fails again, the cycle is `BLOCKED`; never invent a review. A review whose own verdict is `BLOCKED` is not a clean review.

Number the findings `R<n>-1`, `R<n>-2`, ... If the review has no findings, the cycle is `CLEAN`. Go to step 4.

## 2. Triage: worth-it

Reuse the evaluator thread if the caller gave one or this conversation already launched one: send the new findings with `t3_thread_send`. Otherwise launch one; reusing it keeps decisions consistent across rounds.

- `title`: `EVALUATE - <title>`
- `interactionMode`: `"plan"` when supported.
- `message`:
  - `Load and follow the worth-it skill, with these overrides.`
  - the findings and the task context,
  - `Verify each finding in the code end to end before judging it.`
  - `Consider severity, likelihood, actual impact, architectural consequences, regression risk and fix cost.`
  - `If a finding repeats one you decided in an earlier round and the code there has not changed, keep that decision and say so.`
  - `Do not fix anything. Do not ask the user.`
  - `Return one row per finding: ID, short title, decision (FIX, DEFER, REJECT, ASK USER), and a one-sentence reason that names what you checked.`
  - `FIX = real, worthwhile now. DEFER = real but not necessary for this change. REJECT = false, irrelevant or unjustified. ASK USER = needs a product or risk decision.`

You own the final decision. Where you disagree with the evaluator, change the decision and say why. Every finding gets exactly one decision.

Put all `ASK USER` items in one question to the user and wait for the answer before fixing; never guess it. Each answer turns the item into `FIX`, `DEFER` or `REJECT`.

If there is nothing to fix, or `no-fix` was given, go to step 4. Invoking this skill is the user's go-ahead for the `FIX` items; do not ask again.

## 3. Fix

1. Snapshot the workspace first, so you can tell the fixer's change from the changes that were already there: save `git diff HEAD` and `git status --porcelain` to a temp folder (`%TEMP%\review-cycle\<prefix>\` on Windows, `${TMPDIR:-/tmp}/review-cycle/<prefix>/` elsewhere).
2. Load the `fix-in-thread` skill and follow its contract, with these overrides: the workspace strategy from "Before you start", `title` `FIX <n> - <title>`, and your report in step 4 instead of its reply. The brief must stand on its own:
   - the task and the relevant acceptance criteria,
   - each approved finding: ID, severity, `file:line`, reviewer evidence, the expected change and why it was approved,
   - the deferred and rejected findings, with `Do not change these.`
   - `Fix only the approved findings. Do not refactor unrelated code. Preserve the existing architecture unless the finding explicitly requires a change. Do not commit, push, create a PR, create other threads, or touch unrelated files.`
   - the project's checks to run (from its AGENTS.md/CLAUDE.md) and `Report the exact commands and results, exactly what you changed, what remains unresolved, and anything unexpected.`
3. Tell the user in one line that the fixer is running in their workspace, with its link. Wait and read its report.
4. Check the fix yourself; do not trust the summary. Compare the workspace with the snapshot to isolate the fixer's change. Confirm every approved finding is addressed and correct, nothing else changed, and the same problem is not still present elsewhere (grep when useful). Look into any failed check or anything unexpected.

The cycle is `FIXED` when the fix is in and checked. It is `NEEDS_ATTENTION` when the fixer changed nothing, changed unrelated code, missed an approved finding, or its checks fail.

## 4. Report

Reply short, in the user's language:

- Result first: `CLEAN` (no findings, or nothing worth fixing), `FIXED`, `NEEDS_ATTENTION` or `BLOCKED`, with one line why.
- Links: the reviewer, the evaluator, the fixer.
- One row per finding: ID, severity, short title, decision, the reason in one sentence, and for `FIX` whether it was fixed.
- The fixer's checks and their actual results. Never claim a check passed unless you or the fixer ran it and the result was seen.
- After `FIXED`: the fix has not been reviewed yet; `/review-cycle` again reviews it.

Do not commit, push or open a PR.
