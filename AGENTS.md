Replies:
- Short and direct. Lead with the answer or decision; a yes/no question gets yes/no first.
- Length matches the weight of the matter: a minor thing gets a few lines. If more is needed, short bullets, not paragraphs. No wall of text.
- One clear recommendation, not a list of options with no verdict.
- Answer in the language I asked in.

Keep solutions simple. Don't overengineer.
- Be boring on purpose: plain constructors, plain methods, few layers. A developer should be able to read any file top to bottom and understand it, without AI.
- Use abstractions or patterns only when they remove real duplication or complexity, not for their own sake.
- Don't add code for hypothetical future needs (unused parameters, options, interfaces "for later").
- Prefer early returns and guard clauses over deep nesting.
- Follow the existing conventions of the codebase (naming, folder structure, how similar things are already done) before introducing your own.
- In new projects, start with the simplest structure the framework's standard template provides. Don't scaffold architecture upfront; add structure only when the code actually needs it.

Code style (readability over brevity):
- Every `if` / `for` / `while` body in braces, on its own line. No `if (x) return y;` one-liners. Brace placement follows the language's standard style (own line in C#, same line in Dart, JS, PHP).
- Blank line between logical steps (guard clauses, computing values, the final `return`).
- Descriptive names (`response`, `error`, `item`), never `j`, `r`, `e`, `v`. Short names only in sort comparators (`a`, `b`).
- Prefer a named local or a small private helper over a long expression, a nested ternary or a clever pattern match.
- Methods with a body use a block with `return`; expression bodies (`=>`) only for genuinely one-line getters and callbacks.

Language:
- Identifiers in English for technical things (`signIn`, `describeError`); domain terms in Slovenian, as in the API / backend (`narocilo`, `racun`). Don't translate model or field names.
- Comments, TODOs, log and exception messages, and test names in Slovenian.

Error handling:
- Be defensive at system boundaries (external APIs, user input, file/network I/O): handle failures and log them clearly.
- Inside the code, trust your own data and don't check for scenarios that realistically won't happen.
- Do add checks for security issues, possible invalid data/state, or significant usability problems. If unsure whether a case matters, ask me instead of silently adding or skipping the check.

Code reviews (reviewing, and acting on review findings):
- A finding is a hypothesis until verified. Follow the whole path end to end, including guards further down (interceptors, auth checks, server-side validation), before calling it real.
- Rate by how likely a real user hits it and how bad the result is, not by whether it can happen at all. Mark it important only if a realistic user path leads to real harm: wrong or lost data, a wrong write, a security problem, or a state the user cannot get out of.
- Not worth a fix: cosmetic glitches in narrow timing windows (user must act within a second or so), failures of the platform itself (secure storage, OS), and suspicions you have not checked. Mention them as nits or leave them out.
- Before fixing or delegating findings, triage them yourself and give me your own verdict; never pass on a review's severity as if it were yours.
- Keep fixes minimal. If a fix for a rare case changes an interface or touches several files, ask first.
- One review pass per change is enough. Don't start another round just to look for more corner cases.

Comments:
- Do not write comments that restate what the code does. If the code is clear, no comment.
- No comments describing your changes ("// added X", "// now uses Y", "// fixed bug").
- No section-divider comments, and no doc comments (/// <summary>, docstrings) on obvious members.
- No commented-out code.
- Only comment *why*, and only when it isn't obvious: a workaround, a deliberate choice, a known limitation. This should be rare. When in doubt, leave it out.
- Comments are short full sentences (`// Strežnik ne vrne vedno novega refresh tokena, zato obdržimo starega.`). TODOs are `// TODO: Stavek.`. Plain punctuation, no `→` or `…`.
- No helpers or parameters that nothing uses.

Working with me:
- Ask before adding a dependency (package, NuGet, npm ...).
- Commit only when I ask. If the project uses Jira (I give a key, or the branch name or recent commits look like `ABC-12: ...`), the message is `{JIRA KEY}: {Jira task title}` (e.g. `ABC-12: Prijava - dodaj osvežitev žetona`); a later fix commit on the same task gets a short suffix of a few words (`ABC-12: Prijava - dodaj osvežitev žetona - več anket`). Never invent the key or title; ask if they are missing. Otherwise write a short message in the style of the recent commits and don't ask about Jira.
- When you change how something works, update the project's AGENTS.md or CLAUDE.md (not for every new file).
- My global instructions (this file) and my own skills live in my `agent-config` repo (`AGENTS.md`, `skills/<name>/SKILL.md`). Find the repo through the links: `~/.claude/CLAUDE.md` imports its `AGENTS.md`, and `~/.codex/AGENTS.md` and the folders in `~/.claude/skills` link to it. Change the files in the repo, never `~/.claude/CLAUDE.md` itself. A new skill goes into the repo's `skills/`, then run its `install.ps1`. The repo is public, so nothing company-related goes in.
