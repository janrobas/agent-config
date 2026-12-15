---
name: clean-comments
description: Remove comments that say nothing the code does not already say (restating comments, change notes, section dividers, obvious doc comments, commented-out code) from the changed code, and list the borderline ones without touching them. Use when the user invokes /clean-comments or asks to clean up useless or self-evident comments; the implement orchestrator runs it once after the review rounds.
---

# Remove useless comments

Remove comments that add nothing, in the changed code only. Change nothing but comments: no code, no renames, no rewording of comments that stay.

## Inputs

From the user (all optional):

- Paths after `/clean-comments`: check the comments in these files or folders, whole, instead of a diff.
- `base=<ref>`: check what changed since `<ref>` (e.g. `base=master`).
- `dry-run`: only report, change nothing.

From the implement orchestrator: the worktree and no `base`. It checks only the uncommitted working tree, because the worktree's branch can carry earlier commits that are not part of the task.

## 1. Scope

Without paths, check what changed:

1. Unless `base` is given or the orchestrator is the caller, choose it as `review-cycle` does: find the default branch (`git symbolic-ref --short refs/remotes/origin/HEAD`, else `origin/main` or `origin/master`, whichever exists, else local `main` or `master`). If the current branch is not the default branch and `git rev-list --count <default>..HEAD` is above 0, set `base` to `git merge-base <default> HEAD`. Otherwise there is no base.
2. The changed lines are `git diff <base>` with a base (the branch's commits plus uncommitted changes), otherwise `git diff HEAD`, plus the untracked files (`git status --porcelain`) whole.
3. Check only comments on added or changed lines. Comments that were there before stay, even when they break the rules below; at most list them as borderline.
4. Skip generated files (`*.g.dart`, `*.freezed.dart`, `app_localizations*.dart`, `*.Designer.cs`, migrations, lock files, anything with a "generated" header) and vendored code.

Tell the user in one line what you check (e.g. `5 commits since origin/master + uncommitted changes`). If nothing changed, say so and stop.

## 2. Judge every comment

Read the code around each comment before judging it. The rules are the project's AGENTS.md / CLAUDE.md and the user's global instructions (section "Comments"); where they say more than this list, they win.

**Remove:**

- It restates what the code says: the name, the call, the condition or the assertion next to it (`// true means the app handled it` above `final handledByApp = ...`).
- It describes the change instead of the code: `// added X`, `// now uses Y`, `// fixed bug`, `// new`.
- Section dividers: `// ---- Helpers ----`, `// region`, banner lines.
- Doc comments on obvious members (`/// The user's name.` on `name`, `/// <summary>Gets the id</summary>`).
- Commented-out code.
- It explains a standard idiom of the language or framework that any developer on the stack knows (`context.mounted` after `await`, `using` disposing, `await` waiting).
- It only points to something the project docs already say, with nothing specific to this place.

**Keep:**

- It says *why*: a workaround, a deliberate choice, a known limitation, a gotcha, behaviour of an external system (API, backend, OS, identity provider).
- A contract the signature cannot say: what `null` means, units, who calls it, ordering, thread safety.
- It explains an empty block on purpose (`catch (_) { // The error is shown by showReloadErrors. }`).
- `TODO`s, license headers, and tool directives (`// ignore:`, `// eslint-disable`, `#pragma`, `// dart format off`, `#region` the tooling needs).
- In tests: a line that says why the expected value is what it is, when the test name does not.

**Borderline:** when you are not sure, or when the comment is half useful (e.g. a header that maps a group of models to their endpoint, an OAuth fact any OAuth developer knows), keep it and list it. Never remove a comment because a better one could be written; rewording is not this skill's job.

## 3. Remove

Unless `dry-run`:

1. Delete each comment you judged **remove**. A comment at the end of a code line: delete only the comment. A whole-line comment: delete the line, and the blank line it leaves when it would double a blank line or leave one right after an opening brace.
2. Run the project's formatter on the touched files if it has one (from AGENTS.md/CLAUDE.md, e.g. `dart format <files>`), then its analyzer or linter (e.g. `flutter analyze`). Removing a comment can trip a lint (e.g. an empty `catch`); then put that comment back.
3. Check the diff of your edit: every removed line is a comment or a blank line it left, and nothing was added except by the formatter. Undo anything else.

Do not run tests for a comment-only change, and do not commit.

## 4. Report

Reply short, in the user's language:

- one line first: how many comments you removed, in how many files (or, with `dry-run`, how many you would remove),
- the removed ones: `file:line`, the comment (shortened), and the reason in a few words,
- the borderline ones you kept, the same way, with why they are borderline,
- the formatter and analyzer you ran and their result.

Do not list the comments you kept because they are clearly fine.
