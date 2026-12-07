---
name: worth-it
description: Triage review findings (from /review-changes, a PR review, a delegate or a colleague) against the user's principles and coding style, and say which are worth fixing. Use when the user asks whether findings or nits are "worth it", "worth visiting", "worth fixing", or invokes /worth-it.
---

# Are these findings worth fixing?

The user wants your own verdict on review findings, not the review's. Do not fix anything in this skill.

1. **Find the findings.** Usually the latest review in this conversation. If the user passed arguments, they say which (e.g. "#2 and #4", a PR number, pasted text). If unclear, ask.
2. **Verify each one in the code.** A finding is a hypothesis. Read the code it points to and follow the whole path end to end, including guards further down (interceptors, auth checks, server-side validation, dedupe helpers, reloads on resume). Note what you confirmed and what turned out wrong.
3. **Judge each one** by how likely a real user hits it and how bad the result is, not by whether it can happen at all.
   - **Worth fixing:** a realistic user path leads to real harm: wrong or lost data, a wrong write, a security problem, a state the user cannot get out of, or a screen that tells a common user something wrong or misleading.
   - **Skip:** cosmetic glitches in narrow timing windows, failures of the platform itself (secure storage, OS), cases that need unchecked assumptions about the backend or data, edge cases with an easy way out (another tab, reload on resume), and "rules" applied where their purpose does not fit (e.g. logging an expected answer as an error).
   - **Also skip** when the fix costs more than the problem: it changes an interface, touches several files, or adds a layer or helper for a rare case. Say so; if it still matters, it is a question for the user, not a silent skip.
   - Check the fix against the project's CLAUDE.md and the global principles: simple, minimal, no code for hypothetical needs, no new dependency.
4. **Reply short**, in the user's language:
   - one line verdict first: which ones are worth fixing,
   - one bullet per finding: number, short name, **fix** / **skip**, and the reason in one sentence (for a fix also where and roughly what, e.g. "`file.dart:97`: show X when the filter is default"),
   - end with a yes/no question whether to make the fixes. Do not start them before the user agrees.
