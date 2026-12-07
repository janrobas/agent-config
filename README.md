# agent-config

My global instructions and skills for AI coding agents (Claude Code, Codex, OpenCode, T3 Code).
One source of truth, linked into each tool's config folder.

```
AGENTS.md      global instructions
skills/        one folder per skill (SKILL.md)
install.ps1    links everything into place (Windows)
LICENSE        MIT
```

## Install

```powershell
.\install.ps1             # global instructions + skill links
.\install.ps1 -SkillsOnly # only the skill links, global instructions untouched
```

Run it again after adding a skill; it is safe to repeat. Existing files and folders that are not links are renamed to `*.bak-<time>`, not deleted. The generated `~/.claude/CLAUDE.md` is left alone when it already contains the expected import, so a re-run does not pile up backups. `-SkillsOnly` does not touch `~/.claude/CLAUDE.md`, `~/.codex/AGENTS.md` or `~/.config/opencode/AGENTS.md`.

| Tool | Global instructions | Skills |
|---|---|---|
| Claude Code / T3 Code | `~/.claude/CLAUDE.md` (imports `AGENTS.md`) | `~/.claude/skills/<name>` |
| Codex | `~/.codex/AGENTS.md` | `~/.agents/skills/<name>` |
| OpenCode | `~/.config/opencode/AGENTS.md` | `~/.claude/skills`, `~/.agents/skills` |

`AGENTS.md` links are symbolic links: turn on Windows Developer Mode or run as administrator.
Skill folders are junctions and need neither.

## Skills

- `review-changes`: read-only review of the current working tree against its task and acceptance criteria.
- `worth-it`: triage review findings and say which are worth fixing.
- `fix-in-thread`: hand agreed fixes to a new thread and check its diff. Works only in T3 Code (uses its tools).
- `implement`: one command for the full workflow: orchestrate implementation, review, triage and fixes in separate T3 Code threads. Works only in T3 Code (uses its tools).

## How `/implement` works

```mermaid
flowchart TD
    USER["You: /implement task text, the conversation, or from=linear / jira / memorydown"] --> CALLER["Caller thread<br/>resolves the task, writes the brief"]
    CALLER -->|"t3_thread_launch"| ORCH["ORCHESTRATOR thread<br/>owns the task, never writes code"]
    ORCH --> IMPL["IMPL thread<br/>writes the code"]
    IMPL --> REV["REVIEW n thread<br/>read-only, task + acceptance criteria"]
    REV -->|"findings"| EVAL["EVALUATE thread<br/>worth-it: FIX / DEFER / REJECT / ASK"]
    EVAL -->|"approved"| FIX["FIX n thread<br/>approved findings only"]
    FIX -->|"new cycle, max 3"| REV
    REV -->|"no findings"| FINISH["ORCHESTRATOR runs the checks<br/>and writes the final report"]
    EVAL -->|"nothing approved"| FINISH
    FINISH -->|"report + worker links"| CALLER
    CALLER --> USER2["You: inspect the diff, continue in the IMPL thread"]
```

Every worker is a separate T3 thread bound to the orchestrator's worktree, so it sees the real uncommitted changes. `IMPL` and `FIX` write, `REVIEW` and `EVALUATE` are read-only, and only one writer runs at a time. The loop stops when nothing is worth fixing, after three fix cycles, or when the orchestrator needs a decision from you. It ends with `READY_FOR_HUMAN_REVIEW`, `NEEDS_ATTENTION`, `BLOCKED` or `FAILED`; nothing is committed or pushed. Each finished run appends one line to `%LOCALAPPDATA%\t3-implement\runs.log` with the status, cycle and finding counts, so the workflow can be judged after a set of real tasks.

Before launching, the caller checks the current branch against its upstream. On the default branch with unpushed commits it asks whether the new worktree should include them or start from fresh upstream, instead of silently leaving them out.

## License

MIT, see [LICENSE](LICENSE).
