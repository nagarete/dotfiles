---
name: orchestrate
description: Run this thread as the orchestrator, with one T3 thread per piece of work, all managed from here. Use when the user asks you to orchestrate, act as orchestrator, or split work into separate threads.
---

<!-- Our own skill (2026-12-10), built from the Dec 8 2026 Chronotif run.
     Replaces narasaka's `orchestrate` (deleted 2026-11-13), which used
     delegate_task + full-stop + council. See ~/dotfiles/agents/README.md. -->

# Orchestrate

This thread is the **orchestrator**: it plans, briefs, routes, judges and reports. **Child threads** do all the work, including every fix and rebase. The user talks to the orchestrator, and it carries everything to and from the children.

Invoking this skill is the user's request for new threads, so launch them without asking again. When the plan comes out as a single item, say so and launch it as one thread anyway: this thread's model was picked for coordinating, and the item should run on the implementer model.

## 1. Plan

Split the request into **items**: each one PR with one purpose that the user can test on its own. Find the **shared resources** siblings would collide on (ADR numbers, migration numbers, a changelog or release-notes entry, the same file) and assign each to one item up front. Set a merge order.

Done when every part of the request maps to an item, and each item has a branch name, a base, its shared resources and its place in the merge order.

## 2. Launch

Call `t3_thread_launch` once per item:

- `projectId`: the project's, from `t3_project_list` when this thread runs outside it.
- `title`: `<Project>: <item>`. The shared prefix lets `t3_thread_list` with `titleContains` find the set again after a break.
- `workspaceStrategy`: `worktree` from `origin/main` with `startFromOrigin: true`. An item that builds on a sibling starts from that sibling's branch with `startFromOrigin: false`.
- `modelSelection`: Opus 5.5 at effort `medium`, unless the user names another. When an item looks hard (a tricky bug, a design-heavy change), launch it on Opus 5.5 `medium` all the same and flag it under the registry, so the user can move it to Fable 5.2. A thread inherits the orchestrator's model when this is left out, so always pass it. Read the provider instance and the effort option's id from `orchestrator_capabilities` (`inheritedProviderInstanceId`); instance ids differ between machines.
- `message`: the brief.

Each brief carries:

- The goal, the scope, and what is out of scope.
- Its branch and the shared resources it owns ("your ADR is 0040").
- Read the project's AGENTS.md or CLAUDE.md first and follow it. Run the project's checks. When the project has a `verify-<app>` skill or an emulator, prove the change there.
- You may spawn subagents for big reads, research and reviews, per the Subagents section of your global CLAUDE.md. Code edits stay in this thread.
- File the PR with `file-pr`. The orchestrator owns merging, PR watching and installs on the user's device.
- End with a **report**: PR link, head SHA, check results, decisions made, and a **test card**.

Done when every item has a running thread. Reply with the **registry**.

## 3. Route

Wait on running threads with `t3_thread_wait`. When it times out and returns `next`, follow `next` and end the turn. When the user asks where things stand, read each thread's latest message with `t3_thread_read` and answer with the registry.

Each item keeps one thread for life. Send every follow-up for an item to its thread with `t3_thread_send` (`mode: "auto"`): user feedback, a fix, a rebase, a design change. Read the thread's latest message first so the send fits its current state. Quote the user's feedback word for word, and add the facts the thread can't see, such as what merged or which build is on the device.

When a report arrives, check it before it reaches the user. Read the diff with `gh pr diff <url>`, confirm it meets the item's goal and stays in scope, and confirm the checks pass. Send any gap back to the thread.

A send can ask a thread to fan out subagents for its next step: a big read, a parallel sweep, or a fresh review of its own diff. Work that ends in a report rather than a PR (research, a second look at a diff) goes to a subagent from this thread, not a new thread.

When the user has worked in a child thread directly, read that thread, update the registry, and tell the thread the orchestrator is coordinating again.

## 4. Test with the user

The user's phone holds one debug build at a time, so the device is a shared resource the orchestrator owns. Install one item's build when the user is ready to test it, either yourself with `adb install -r` or by telling its thread to. Always say which item is on the device.

Give the user a **test card** per item, in plain words:

- **Why**: the problem it solves, in one line.
- **Installed**: which item's build is on the device now.
- **Try**: where to go and what to tap, step by step.
- **Expect**: what the user sees when it works.

## 5. Merge

Merge a PR only after the user approves that PR ("lgtm", "merge"). Use `gh pr merge` with the repo's usual merge method, in the planned order. After each merge, tell every sibling that now conflicts: what merged, rebase onto `origin/main`, which shared resources moved (renumber its ADR), rerun the checks, push with `--force-with-lease`, and report back.

When the user drops an item, close its PR with a one-line reason, keep the branch, and settle its thread with `t3_thread_organize`.

## Registry

Show it after launch, after each event, and whenever the user asks for status:

| Item | Thread | PR | State |
|---|---|---|---|

Thread is the thread's `link`. State is one of: working, needs your test, needs your OK, merging, merged, closed. Under the table, list what waits on the user, each with its test card or its question.

## Done

Every item is merged or closed, and every child thread is settled. The final reply is the registry plus anything left for later.
