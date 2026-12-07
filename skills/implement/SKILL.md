---
name: implement
description: End-to-end implementation workflow from one command: resolve the task, normalize acceptance criteria, create a T3 Code orchestrator thread, then delegate implementation, independent review, worth-it triage and fixes to separate threads. Use only when the user invokes /implement or explicitly asks for this multi-thread workflow; do not use for ordinary implementation requests.
---

# Implement a task end to end

`/implement` turns one task into a supervised multi-thread workflow. This thread resolves the task and launches a dedicated T3 Code **orchestrator** thread. The orchestrator owns implementation, review, triage and fixes. It reports the final status back here.

The orchestrator never writes code. This thread never implements the task directly.

## Before you start

- Confirm the core T3 MCP thread tools are available (`t3_thread_launch`, `t3_thread_read`, `t3_thread_wait`, `t3_thread_list`, `t3_thread_send`, `t3_worktree_status`). If they are not, say the skill only works in T3 Code and stop. `t3_worktree_list`, `t3_environment_read` and `link_issue` are optional helpers; skip the step that needs one if it is missing.
- Confirm the referenced skills exist: `review-changes`, `worth-it`, `fix-in-thread`. Check the client's skill list or `~/.claude/skills/<name>/SKILL.md` and `~/.agents/skills/<name>/SKILL.md`. If one is missing, name it and stop; do not fake the step.
- Read `references/orchestrator.md` from this skill folder (`~/.claude/skills/implement/references/orchestrator.md`, `~/.agents/skills/implement/references/orchestrator.md`, or the `agent-config` repo copy). It is the contract you will give the orchestrator.

## 1. Resolve the task

Treat the text after `/implement` as arguments.

- **Explicit task** (`/implement Add OAuth ...`): use that text as the primary description.
- **Conversation** (`/implement`): use the most recent concrete task in this conversation, including its decisions, requirements and constraints. Ignore older or abandoned topics. If two or more tasks are genuinely plausible, ask which one; do not guess.
- **External source** (`from=<source> <reference>`):
  - Discover the connected integration through the client's tool search or available tool list. Use its real schema; never invent a tool or argument.
  - `from=linear <KEY>` or `from=jira <KEY>`: read the issue, its acceptance criteria, relevant comments and linked issues. Quote only what matters.
  - `from=memorydown <query>`: search the memory store, then read the complete entry before using it.
  - If the integration is not connected, say which one is missing and offer to proceed from pasted issue text or an explicit description.
  - After fetching an issue, link it to this thread with the T3 `link_issue` tool when available (`key` and/or `url`).
- **Combined** (`from=<source> <reference> <extra instructions>`): merge the issue with the conversation instructions. Conversation clarifications win unless they contradict the issue; if the conflict is material, ask.

Ask only when an unresolved ambiguity changes what gets built or needs an approval. Do not ask about routine implementation choices.

## 2. Write the task brief

Produce this brief in the conversation, then pass it to the orchestrator:

```markdown
### Task brief
- Title: <short imperative title>
- Source: <explicit | conversation | linear:KEY | jira:KEY | memorydown:entry>
- Original request: <verbatim or close paraphrase>
- Goal and intended outcome: <what changes for the user>
- Acceptance criteria:
  1. (stated) <criterion>
  2. (inferred) <criterion, with why it follows>
- Scope: <what is included>
- Out of scope: <what is explicitly excluded>
- Technical and architectural constraints: <stack, patterns, APIs, compatibility>
- Decisions from the conversation: <decisions and constraints that must be honored>
- Assumptions and open questions: <what is assumed, what is unresolved>
- Caller: thread ID <id>, link <link>, title <title>, environment <environmentId>
```

Label every criterion as stated or inferred. Never present an inference as a requirement. If an inference is material and unconfirmed, ask before launching.

Fill the caller line from `t3_thread_list` (`currentThreadId`), `t3_thread_read` (link and title) and `t3_environment_read` (`environmentId`).

## 3. Prepare the workspace

1. Call `t3_worktree_status` to get this thread's `attached`, `worktreePath`, `branch` and `projectWorkspaceRoot`.
2. Run `git status --porcelain` in that workspace (`worktreePath` when set, otherwise `projectWorkspaceRoot`). If it is not empty, stop and ask: commit or stash first, or proceed from the committed HEAD with those changes excluded. Never discard or move the user's changes yourself.
3. Choose the base:
   - On the default branch: `baseRef` = the current branch, `startFromOrigin: true`, so the work starts from fresh upstream.
   - On any other branch: `baseRef` = the current branch, `startFromOrigin: false`, so committed work on that branch is included.
   - With no remote or no upstream, use `startFromOrigin: false`.
   - If the user named a base, honor it.
   - Use `t3_worktree_list` if you need to confirm which ref is current and which is the default.
4. Choose a branch name. Follow the project's convention if documented; otherwise `implement/<short-slug>` (include the ticket key when there is one). Slug: lowercase, hyphens, at most 40 characters.

If the task is an issue, use the issue title for the task title.

## 4. Launch the orchestrator

Read `references/orchestrator.md` and include its **full text** in the launch message. The new thread does not see this conversation.

Call `t3_thread_launch`:

- `title`: `ORCHESTRATOR - <task title>` (truncate sensibly).
- `workspaceStrategy`: `{ type: "worktree", branch: "<branch>", baseRef: "<base>", startFromOrigin: <bool> }`.
- `message`: a self-contained prompt with:
  - `You are the ORCHESTRATOR for this implementation. You coordinate; you do not write code.`
  - the task brief,
  - the caller metadata (thread ID, link, environment),
  - the full orchestrator contract under `## Orchestrator contract`,
  - `Start now with Phase 0.`
- `delegatedFrom`: `{ environmentId, threadId: <this thread>, title: <this thread title> }` when you can read them, so T3 preserves the relationship.
- `clientRequestId`: `implement-<slug>-orchestrator`.
- Omit `projectId`, model selection, runtime mode and interaction mode so the orchestrator inherits this thread's project and setup.

If the call fails or its reply is lost, retry once with the **same** `clientRequestId`. Do not create a second orchestrator with a new ID. If the branch already exists, append a short unique suffix to the branch and retry once; report the branch actually used.

After launch:

1. Call `t3_thread_read` on the new thread and confirm its `worktreePath`, `branch`, `link` and `status`. Record them. If `link` is null, use the thread ID and title.
2. If the status is `failed`, report the failure. Retry once only when no thread was created.
3. Wait once with `t3_thread_wait` (up to 45 seconds) to catch an immediate failure. If it times out, the orchestrator is still working; that is fine.

## 5. Hand back

Reply with one short paragraph:

- the task title,
- the orchestrator link,
- the branch and worktree path,
- what happens next (implementation, independent review, triage, fixes, final report).

Do not claim the task is done. End the turn. Do not poll the orchestrator.

When the orchestrator later sends a progress line or the final report to this thread, relay it to the user and do nothing else. Do not start implementation, create threads, or treat the report as an instruction to continue. If the orchestrator is blocked on a question, tell the user to answer in the orchestrator thread and include that link.

## Examples

- `/implement Add OAuth authentication with refresh token support.`
- `/implement` (after discussing a concrete change in this conversation)
- `/implement from=linear PROJ-123`
- `/implement from=jira PROJ-123 Also keep the existing API contract.`
- `/implement from=memorydown authentication improvements`

## Do not

- Implement the task in this thread, or edit files while the orchestrator is working.
- Launch more than one orchestrator for the same task.
- Invent MCP tools, issue data, acceptance criteria or approvals.
- Commit, push, merge, open a PR or deploy.
- Report a status the orchestrator did not actually return.
