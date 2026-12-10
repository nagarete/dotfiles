# Subagents

Any thread may spawn subagents, including threads an orchestrator started. A subagent is worth it when it keeps this thread's context lean:

- Bulk reading this thread only needs the conclusion of: searching a codebase, reading logs, many web pages.
- Independent jobs that run in parallel.
- A fresh-eyes review of a diff, briefed with the code rather than your own conclusion.

Keep in this thread: work that takes a few tool calls, material this thread has already read (a subagent can't use this thread's prompt cache and pays full price to read it again), a chain of steps that each need the last one's result, and every code edit and judgment call. Code that needs a second worker becomes its own T3 thread, not a subagent.

Pick the subagent's model by the job:

| Job | `model` |
| --- | --- |
| Find files, read logs, summarize, broad brainstorm fan-out | `haiku` |
| Research that has to be right, investigation, review, drafting | `sonnet` |
| Anything else | omit (runs on this thread's model) |

Fable runs only when the user asks for it. Source: claude.dev, "Which Claude model should you build with?" (Nov 2026).

# Test data

Test notifications, screenshots, fixtures and demo content use made-up names (like Chronotif's samples: Maya Chen). Never use the names of people in the user's life: PRs and screenshots are public.
