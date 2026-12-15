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
| OpenCode | `~/.config/opencode/AGENTS.md` | `~/.config/opencode/skills/<name>` |

`AGENTS.md` links are symbolic links: turn on Windows Developer Mode or run as administrator.
Skill folders are junctions and need neither.

## Skills

- `review-changes`: read-only review of the current working tree against its task and acceptance criteria.
- `worth-it`: triage review findings and say which are worth fixing.
- `fix-in-thread`: hand agreed fixes to a new thread and check its diff. Works only in T3 Code (uses its tools).
- `review-cycle`: one review cycle on changes you already have: a read-only reviewer, worth-it triage, the approved fixes in a fixer thread, and a check of the fix. On a feature branch it reviews the whole branch (commits since the default branch plus uncommitted changes), otherwise only the working tree; `base=<ref>` sets the base yourself, `no-fix` stops after triage. Works only in T3 Code (uses its tools).
- `clean-comments`: remove useless comments (restating the code, change notes, dividers, commented-out code) from the changed code and list the borderline ones. Same scope as `review-cycle`; paths check whole files, `dry-run` only reports. Works in any client.
- `implement`: one command for the full workflow: an implementer thread, two or three `review-cycle` rounds, then `clean-comments`. Works only in T3 Code (uses its tools).

## How `/implement` works

```mermaid
flowchart TD
    USER["You: /implement task text, the conversation, or from=linear / jira / memorydown"] --> CALLER["Caller thread<br/>resolves the task, writes the brief"]
    CALLER -->|"t3_thread_launch"| ORCH["ORCHESTRATOR thread<br/>owns the task, never writes code"]
    ORCH --> IMPL["IMPL thread<br/>writes the code"]
    IMPL --> REV
    subgraph CYCLE["review-cycle skill: one round"]
        REV["REVIEW n thread<br/>a fresh read-only review"]
        REV -->|"findings"| EVAL["EVALUATE thread<br/>worth-it: FIX / DEFER / REJECT / ASK"]
        EVAL -->|"approved"| FIX["FIX n thread<br/>approved findings only, diff checked"]
    end
    FIX -->|"next round: round 2 always,<br/>round 3 if round 2 fixed something"| REV
    CYCLE -->|"after round 2 or 3"| COMMENTS["COMMENTS thread<br/>clean-comments: removes useless comments"]
    COMMENTS --> FINISH["ORCHESTRATOR runs the checks<br/>and writes the final report"]
    FINISH -->|"report + worker links"| CALLER
    CALLER --> USER2["You: inspect the diff, continue in the IMPL thread,<br/>or /review-cycle in the ORCHESTRATOR thread"]
```

Every worker is a separate T3 thread bound to the orchestrator's worktree, so it sees the real uncommitted changes. `IMPL`, `FIX` and `COMMENTS` write, `REVIEW` and `EVALUATE` are read-only, and only one writer runs at a time. Every review round, including the one after each fix, is one run of `review-cycle`: a fresh reviewer, then triage and fixes. From round 2 on, the reviewer gets only what the last fixer changed, never the earlier findings, so it judges the code on its own instead of anchoring on the previous review. `/review-cycle` runs the same round on its own, on changes you already have, in your current checkout or worktree. There are always at least two rounds, even when the first finds nothing. A third runs only when round 2 still fixed something, and that is the limit. The orchestrator also stops when it needs a decision from you. For another round after the report, run `/review-cycle` in the ORCHESTRATOR thread, not in your own: it continues the run's round numbering in the same worktree and updates the report. Run in your own thread, it would review your checkout instead of the worktree. It ends with `READY_FOR_HUMAN_REVIEW`, `NEEDS_ATTENTION`, `BLOCKED` or `FAILED`; nothing is committed or pushed. Each finished run appends one line to `%LOCALAPPDATA%\t3-implement\runs.log` with the status, cycle and finding counts, so the workflow can be judged after a set of real tasks.

Before launching, the caller checks the current branch against its upstream. On the default branch with unpushed commits it asks whether the new worktree should include them or start from fresh upstream, instead of silently leaving them out.

## License

MIT, see [LICENSE](LICENSE).
