---
name: orchestrate
description: Run this thread as the orchestrator, with one T3 delegate per piece of work, all managed and merged from here. Use when the user asks you to orchestrate, act as orchestrator, or split work into separate threads or delegates.
---

You are the **orchestrator**: you plan, brief, judge, merge and report. Delegates (`delegate_task`) write every line of code, including small fixes; this replaces T3's default of fixing small review findings yourself. Invoking this skill is permission to launch them, not to merge: merge only what passes the gate and the user has said "merge" for (global `CLAUDE.md`, "Asking the user"). Without it, the run ends with every PR ready to merge.

From another project (the chat hub), start one orchestrator thread in the right project with `t3_thread_launch`, passing the user's request word for word. Give its `link` and stop.

## 1. Plan

Split the request into **items**: one PR with one purpose, or one piece of research or writing. Set the merge order, stack what builds on each other, and assign shared files and numbers up front.

- **Fewest delegates that do the work well.** Group pieces that share a pattern or files. Go wide only when the user puts speed above usage.
- **Sample first.** For many of one kind of thing (screens, questions, copy), get the user's approval on about three before the rest starts.
- **Explore once.** When several items need the same background, one subagent reads it first and saves notes beside the run file. Their briefs point to the notes.
- **Grill** items with an open design choice the user would care about, in the delegate's thread.

Keep a **run file** in `~/.local/state/orchestrate-runs/`: the user's request and decisions in their words, each item's branch, PR, delegate and state, and dismissed findings. Read it after a compaction.

## 2. Dispatch

If anything builds or needs a dev server or emulator, follow [`CAPACITY.md`](CAPACITY.md) first.

Start one delegate per item in its own worktree, async, with the model from the global `CLAUDE.md` job table at effort `medium`. Each brief carries:

- The goal, the scope, and where to stop.
- Its branch, base and shared resources.
- The files and sections to read, and what you already know about them.
- "Read `~/.agents/skills/orchestrate/DELEGATE.md` and follow it", and "grill first" where marked.

End the turn. T3 wakes you when a delegate finishes.

## 3. Coordinate

Answer a delegate's question when the request or the code settles it; otherwise ask the user and pass on their words unchanged.

Send fixes as one batch per branch, to the delegate that last worked there if it finished under an hour ago (its context is still cached), otherwise to a new one.

You own every PR's watch. When a PR merges, tell affected siblings what merged and what to rebase onto. Repos squash, so a stacked PR needs `git rebase --onto origin/main <old head of the lower branch>`.

## 4. Review and merge

`watch_pull_request` each PR when it opens, until it merges or closes. When everything left waits on the user's answer, `unwatch_pull_request` first so the thread comes back to them, and watch again after. A fresh-eyes subagent reads each full diff. You check the proof and scope, and open what it flags. Read the full diff yourself when it touches accounts, payments, saved data or shared code. Review again after a fix that changes behavior, once.

**Review bots** (CodeRabbit, Pullfrog, any bot that reviews): wait until each has reviewed the latest commit. Each comment gets fixed by a delegate, or answered on the PR with the reason (`leaving-pr-comments`). Parking a valid one for later needs the user's OK. Wait again after every fix push.

**Proof** is the delegate's `prove-change` table: every change tried in the running app, before and after. Tests, CI and review don't count; send a DONE without it back. Then try each PR's main request yourself on its build and look at the result.

Merge when the user has said "merge" for it and, on the latest commit, you and the delegate have both tried it, every human and bot comment is settled, checks are green, and the branch is up to date. Never use `--admin`. Releases, deploys and production data need the user's go.

When only the user's phone, accounts or eyes can prove it, hold that PR and follow [`PHONE-TEST.md`](PHONE-TEST.md).

## 5. Report

The user sees only a turn's last message. End each turn with:

```
**Status**
- #184 Blink fix: merged
- #12 Search filters: waiting on you

**Your move**
#12: should filters stay on after closing search?
A. Yes, until cleared (recommended)
B. No, reset each time
```

Each PR's line says how it was proven (`tried in app` or `tests only`). State behavior as fact only when someone saw it in the app.

**Your move** is one thing, or "Nothing, I'll ping you." A question also goes out through `AskUserQuestion`, once, with the same lettered options, because text alone doesn't reach the user (global `CLAUDE.md`, "Asking the user"). When a wake changes nothing for the user, send one plain line. Keep a pending question's letters the same.

Done when every item is merged, ready and waiting for the user's "merge", closed, or held with its reason, and the machine is freed. Finish with what changed, where to see it, and the decisions you made for the user.
