---
name: review-changes
description: Read-only review of the implementation in the current working tree (or a given diff) against its task and acceptance criteria; report verified bugs, security problems, regressions and missing functionality with severity, evidence and file:line. Use when the user invokes /review-changes or the implement workflow needs an independent review. For a general PR review, use the client's own code-review command.
---

# Review changes

Review the actual code, not a summary. This skill is read-only: never edit, stage, commit, revert or delete anything, and never apply a fix. If you find a problem, report it.

1. **Collect the actual changes.**
   - Always inspect the working tree, even when a task, acceptance criteria or brief was supplied. Start with `git status --porcelain`, `git diff`, `git diff --cached` and `git ls-files --others --exclude-standard`. Read every changed and new file that matters.
   - If a base ref or PR was supplied, inspect against it as well (`git diff <base>...HEAD`, `git log <base>..HEAD`, or the PR diff). The brief says what was intended; the working tree says what was done.
   - Use the task and acceptance criteria to establish intended behavior, never as a reason to skip the code.
   - Separate the changes belonging to this task from unrelated pre-existing ones. Do not review the unrelated ones unless they affect this task, and never silently omit a relevant change: say what you left out and why.

2. **Understand the intent.** Read the task and acceptance criteria. Read the surrounding code and the project's AGENTS.md/CLAUDE.md conventions. Check how similar things are already done.

3. **Verify each finding end to end.** A finding is a hypothesis until you follow the real path: callers, guards, interceptors, auth checks, validation, error handling, retries, data reloads. Check whether a guard further down already prevents the problem. Drop what you cannot confirm.

4. **Look for real defects**, in this order:
   - security problems and unsafe data handling,
   - wrong or lost data, wrong writes, broken state the user cannot get out of,
   - regressions in existing behavior,
   - missing or incomplete acceptance criteria,
   - error handling at system boundaries (input, network, files, external APIs),
   - missing tests for changed behavior.
   Ignore pure style preferences and cosmetic nits unless they hide a real defect.

5. **Rate by realistic harm**, not by whether it can happen at all. Use critical / high / medium / low:
   - critical: security, data loss or a crash on a normal path,
   - high: wrong behavior a normal user hits,
   - medium: edge case or quality issue worth noting,
   - low: minor or cosmetic.

6. **Report** in this shape:
   - verdict: APPROVE / CHANGES_NEEDED / BLOCKED,
   - acceptance criteria checklist, each marked met / not met / not verifiable, with evidence,
   - numbered findings: severity, short title, `file:line`, evidence (what happens and the realistic path), why it matters, suggested direction (not a patch),
   - checks you ran and their actual results,
   - anything you could not verify.

Do not fix anything, even a one-line change. Do not claim a test passed unless you ran it and saw the result.
