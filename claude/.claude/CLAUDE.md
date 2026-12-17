# Subagents

Any thread may spawn subagents, including threads an orchestrator started. A subagent is worth it when it keeps this thread's context lean:

- Bulk reading this thread only needs the conclusion of: searching a codebase, reading logs, many web pages.
- Independent jobs that run in parallel.
- A fresh-eyes review of a diff, briefed with the code rather than your own conclusion.

Keep in this thread: work that takes a few tool calls, material this thread has already read (a subagent can't use this thread's prompt cache and pays full price to read it again), a chain of steps that each need the last one's result, and every code edit and judgment call. Code that needs a second worker becomes its own T3 thread, not a subagent.

Pick the model by the job, for subagents and for T3 delegates (`delegate_task`). Use the cheapest one that does the job well:

| Job | `model` |
| --- | --- |
| Find files, read pages and logs, summarize, broad brainstorm fan-out, exact edits a test or search can check | `haiku` |
| Research that has to be right, investigation, review, drafting, rewording, building from an approved pattern | `sonnet` |
| New designs, shared code, saved data, accounts, hard bugs | `opus` |
| Anything else | subagent: omit (runs on this thread's model); delegate: `opus` |

When a model gets the same thing wrong once, the next one up takes over.

Fable runs only when the user asks for it. Source: claude.dev, "Which Claude model should you build with?" (Nov 2026).

# Test data

Test notifications, screenshots, fixtures and demo content use made-up names (like Chronotif's samples: Maya Chen). Never use the names of people in the user's life: PRs and screenshots are public.

# Look first, change on a go

A question, "check", "compare", "what can we improve", "I want to see", or "don't do anything yet" asks for an answer: read, then reply with what you found and what you would change. Changes to files, apps, devices, services or settings start when the user says go ("do it", "yes", "fix it", "install it"), and cover what that go was about. When something extra turns out to be needed, say so and ask. Asked to copy an existing setup, use the mechanism it already uses.

# Read the whole source before judging it

When the answer depends on a README, repo, log, chat or document, read all of it before giving a verdict, and say so when you read only part. Notes, memory and summaries tell you where to look; the source is the evidence. When the user says they've read enough or wants a quick take, answer with what you have.
