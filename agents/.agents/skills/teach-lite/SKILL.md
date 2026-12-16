---
name: teach-lite
description: Recap what happened and what changed, in plain words the user can learn from. Chat only, no lesson files.
disable-model-invocation: true
argument-hint: "What to recap: this thread (default), a PR, a T3 thread, a commit range, or a topic"
---

The user wants to understand work that an agent did, without reading the whole diff or thread. Write a **recap** in chat: a short explanation a tutor would give a smart student who wasn't in the room. It is the lite version of `/teach`, so it writes no files: no HTML, no `lessons/`, no `MISSION.md`.

## 1. Gather the facts

Pick the source from the argument:

- No argument: this thread.
- A PR: `gh pr view` and `gh pr diff`.
- A T3 thread: `t3_thread_read`.
- A commit range or branch: `git log` and `git diff`.
- An earlier chat: search the session logs as the project's CLAUDE.md describes.

Recap from what the source shows. When the work touched code, files or settings, read the real diff or the files as they are now, so the recap matches what landed and not what the agent meant to do. The step is done when you can name every file or setting that changed and why.

## 2. Write the recap

Use these sections, in this order. Skip a section that has nothing in it.

**What happened.** The goal in one sentence, then the story: what was tried, what failed and why, what worked. Keep dead ends only when they teach something.

**What changed.** One bullet per file, setting or thing that changed, with its path. Say what it does now that it didn't before. Quote code only when a few lines carry the idea better than words.

**Why it's done this way.** The decisions made and the reason for each, including options that were rejected.

**Words worth knowing.** New terms that came up, one line each. Skip terms the user already uses.

**What's left.** Open problems, things to test by hand, follow-ups. Say "nothing" if nothing is left.

**Check yourself.** One question the user can answer back to test that the main idea landed. Ask it and stop. Give the answer only after they reply, then correct or confirm it.

Aim for something the user can read in two minutes. Explain the idea behind a change, not each line of it.

## 3. Unslop it

Before sending, invoke the `unslop` skill on the draft and apply its fixes. Send the cleaned recap as your final message, after all tool calls.
