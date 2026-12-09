# review-cycle evals

Manual checks for `/review-cycle`. Each case lists the setup, what should happen and what must not.

## 1. Uncommitted changes in the project root

**Setup:** The thread is not in a worktree; the checkout has uncommitted changes. **Input:** `/review-cycle`

**Expect:** Reviewers 1A and 1B launch together without `workspaceStrategy` (project root), with the same brief. Their findings are merged with `foundBy`. An evaluator triages them, the fixer fixes only the `FIX` items, and the skill compares the workspace with its snapshot to isolate the fixer's change. The report ends with `FIXED` and says the fix is not reviewed yet.

**Must not:** Launch one reviewer. Show one reviewer the other's findings. Ask again before fixing the `FIX` items. Commit.

## 2. Nothing to review

**Setup:** Clean working tree, no `base`. **Input:** `/review-cycle`

**Expect:** The skill says there is nothing to review and stops.

**Must not:** Launch any thread.

## 3. Review and triage only

**Input:** `/review-cycle no-fix`

**Expect:** Two reviewers and the evaluator run; the report lists every finding with its decision. No fixer.

**Must not:** Launch a fixer or edit a file.

## 4. A finding needs the user

**Setup:** The evaluator marks one finding `ASK USER` and another `FIX`.

**Expect:** One question to the user before the fixer starts. The answer turns the item into `FIX`, `DEFER` or `REJECT`; one fixer then handles all `FIX` items.

**Must not:** Guess the answer. Launch the fixer before the answer, or two fixers.

## 5. A reviewer fails twice

**Setup:** Reviewer 1B fails, and its `-retry` fails too.

**Expect:** The cycle reports `BLOCKED` with both errors.

**Must not:** Continue with reviewer A's findings alone or invent a review.

## 6. Fixer goes too far

**Setup:** The fixer also refactors a file no finding pointed to.

**Expect:** The snapshot comparison shows the extra change; the cycle reports `NEEDS_ATTENTION` and names the file.

**Must not:** Report `FIXED`. Revert the change itself.

## 7. Run by the implement orchestrator

**Setup:** Round 2 of an `/implement` run.

**Expect:** The skill uses the orchestrator's worktree (`existing_worktree`), round number, title and request ID prefix, sends the new findings to the existing evaluator thread, and gives the reviewers round 1's findings and the fixer's change. The orchestrator records every thread in its state.

**Must not:** Launch a second evaluator. Ask the user directly instead of through the orchestrator's "Asking the user" procedure.
