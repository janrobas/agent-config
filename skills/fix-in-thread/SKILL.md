---
name: fix-in-thread
description: Hand agreed fixes (e.g. accepted review findings) to a new T3 Code thread, wait for it, then check its diff here. Use when the user says to do fixes "in a separate thread" or invokes /fix-in-thread.
---

# Fixes in a separate T3 Code thread

The user wants the agreed fixes done in a new T3 Code thread, and then wants you to check them here.

1. Make sure it is clear which fixes are agreed. If the user passed arguments, they say which ones (e.g. "#2 and #3"). If unclear, ask.
2. Load the tools with ToolSearch: `select:mcp__t3-code__t3_thread_launch,mcp__t3-code__t3_thread_wait,mcp__t3-code__t3_thread_read,mcp__t3-code__t3_worktree_status`.
3. Check `t3_worktree_status`. Launch the thread with `t3_thread_launch` (inherit model and modes). If this thread is in a worktree, pass `workspaceStrategy: { type: "existing_worktree", worktreePath: "<worktreePath>" }`; otherwise omit it. The default is the project root, not your worktree. Title: `<branch or ticket>: <short summary>`. The brief must stand on its own, because the thread does not see this conversation:
   - repo path and branch,
   - each fix: file, line, exactly what to change and why, as decided here (also what is deliberately left out),
   - "Follow the project's AGENTS.md/CLAUDE.md. Do not commit. Do not change anything else.",
   - the project's checks to run (from its CLAUDE.md, e.g. format, analyze, tests),
   - "When you finish, reply with the `git diff`, the results of the checks and anything unexpected. I will check the fixes."
4. Tell the user in one line that the thread is running, with its `link`.
5. Wait with `t3_thread_wait` (repeat on timeout). Do not poll in other ways.
6. Check the fixes yourself, do not trust the thread's summary: run `git status` and `git diff`, check that every fix is there and correct, nothing else changed, and the same thing is not still done the old way elsewhere (grep). If the thread reports failed checks or something unexpected, look into it.
7. Reply briefly: the thread's link, a verdict (ok / what is wrong) and one bullet per fix. Do not commit unless the user asks.
