---
name: orchestrate
description: Run this thread as the orchestrator, with one T3 thread per piece of work, all managed from here. Use when the user asks you to orchestrate, act as orchestrator, or split work into separate threads.
---

<!-- Our own skill (2026-12-10), built from the Dec 8 2026 Chronotif run.
     Replaces narasaka's `orchestrate` (deleted 2026-11-13), which used
     delegate_task + full-stop + council. See ~/dotfiles/agents/README.md. -->

# Orchestrate

This thread is the **orchestrator**: it plans, briefs, routes, judges and reports. **Child threads** do all the work, including every fix and rebase. The user talks to the orchestrator, and it carries everything to and from the children, with one exception: **grilling**, the design session before a build, happens in the child thread itself, in as many rounds as the item needs. The user opens a child thread only when the orchestrator sends them there to grill.

Invoking this skill is the user's request for new threads, so launch them without asking again. When the plan comes out as a single item, say so and launch it as one thread anyway: this thread's model was picked for coordinating, and the item should run on the implementer model.

## 1. Plan

Split the request into **items**: each one PR with one purpose that the user can test on its own. Find the **shared resources** siblings would collide on (ADR numbers, migration numbers, a changelog or release-notes entry, the same file) and assign each to one item up front. Set a merge order.

A **test environment** that takes one run at a time (an emulator, a device, a staging server) is a shared resource too. Read the project's `verify-<app>` skill for its limit and plan for it: one instance per thread where the skill allows it, otherwise the threads take turns and each releases it when its PR is filed.

Mark an item a **spike** when its core question can't be answered in the project's test environment: real hardware, a third-party service, production data. A spike thread builds the smallest thing that answers the question, with logging and without settings UI, ADR or PR. The user tries it, this thread reads the result, and a spike that works becomes a normal item in the same thread.

When the request comes from a customer's message, draft the acknowledgement and any question for them now, for the user to send while the threads build.

Done when every part of the request maps to an item, and each item has a branch name, a base, its shared resources and its place in the merge order.

## 2. Launch

Call `t3_thread_launch` once per item:

- `projectId`: the project's, from `t3_project_list` when this thread runs outside it.
- `title`: `<Project>: <item>`. The shared prefix lets `t3_thread_list` with `titleContains` find the set again after a break.
- `workspaceStrategy`: `worktree` from `origin/main` with `startFromOrigin: true`. An item that builds on a sibling starts from that sibling's branch with `startFromOrigin: false`.
- `modelSelection`: Opus 5.5 at effort `medium`, unless the user names another. When an item looks hard (a tricky bug, a design-heavy change), launch it on Opus 5.5 `medium` all the same and flag it under the registry, so the user can move it to Fable 5.2. A thread inherits the orchestrator's model when this is left out, so always pass it. Read the provider instance and the effort option's id from `orchestrator_capabilities` (`inheritedProviderInstanceId`); instance ids differ between machines.
- `message`: the brief.
- `outputSchema`: the report schema below. A thread talks to the orchestrator only through `t3_submit_output` with this schema, and its `status` says why:
  - `grilling`: it needs a grilling round with the user before it builds. `summary` gives the reason in one line.
  - `grilled`: the round ended. `decisions` lists what was settled, and the thread goes on building.
  - `question`: one decision it can't make alone (an either-or, a go-ahead). `summary` spells it out with the options and its recommendation. It waits for the answer.
  - `done`: the work is finished. The PR fields are filled.

```json
{"type":"object","required":["status","summary"],
 "properties":{"status":{"enum":["grilling","grilled","question","done"]},"summary":{"type":"string"},
 "decisions":{"type":"string"},"pr":{"type":"string"},"headSha":{"type":"string"},"checks":{"type":"string"},
 "proof":{"type":"string"},"untested":{"type":"string"},"testCard":{"type":"string"}}}
```

Each brief carries:

- The goal, the scope, and what is out of scope.
- Its branch and the shared resources it owns ("your ADR is 0040").
- Read the project's AGENTS.md or CLAUDE.md first and follow it. Run the project's checks. When the project has a `verify-<app>` skill or an emulator, prove the change there, with test data shaped like what the real source sends.
- You may spawn subagents for big reads, research and reviews, per the Subagents section of your global CLAUDE.md. Code edits stay in this thread.
- File the PR with `file-pr`. The orchestrator owns merging, PR watching and installs on the user's device.
- **Grilling** happens here, with the user, before any build: the first round and any later one (a spike or the user's feedback reopening the design). Submit `grilling` before each round and `grilled` when it ends; the turns in between submit nothing.
- Every other question for the user goes through the orchestrator: submit `question` and stop. A design rethink is a grilling round; a single choice is a question.
- Finish by submitting `done`: PR link, head SHA, check results, decisions made, the proof (screenshots or output), what the test environment couldn't show, and a **test card** for that part.

Done when every item has a running thread and this thread is waiting on each one (section 3). Reply with the **registry** as the turn's last message.

## 3. Route

Launched threads are top-level, not children: T3 never wakes this thread when one finishes. Only a pending `t3_thread_wait` does. So every turn of this thread, the launch turn included, ends with a wait on each unfinished item:

- Call `t3_thread_wait` with `untilOutput: true` on each item's thread. It returns when the thread submits a report and stays pending through the grilling turns in between.
- When it times out and returns `next`, follow `next`, reply, and end the turn. That is what wakes this thread later.
- When it returns a report, act on its `status`, then wait again on the items still open:
  - `grilling`: tell the user which thread wants them, why, and its link. State "grilling".
  - `grilled`: note the decisions in the registry. State "working".
  - `question`: put it to the user in full in the reply. When they answer, send the answer word for word.
  - `done`: check it (below).

Every `t3_thread_send` to an item (a fix, a rebase, feedback) passes the same `outputSchema`, and is followed by the same wait. When the user asks where things stand, read each thread's latest message with `t3_thread_read`, answer with the registry, and leave the waits in place.

Each item keeps one thread for life. Send every follow-up for an item to its thread with `t3_thread_send` (`mode: "auto"`): user feedback, a fix, a rebase, a design change. Read the thread's latest message first so the send fits its current state. Quote the user's feedback word for word, and add the facts the thread can't see, such as what merged or which build is on the device. Pass on only what the user said: when a reply could mean either build or drop, ask the user one question first.

When a report arrives, check it before it reaches the user. Read the diff with `gh pr diff <url>`, confirm it meets the item's goal and stays in scope, and confirm the checks pass. Then run a fresh-eyes review subagent on the diff, briefed with the item's goal and the code, without your own read. Send any gap back to the thread. An item reaches "needs your OK" only with its diff read and reviewed.

A send can ask a thread to fan out subagents for its next step: a big read, a parallel sweep, or a fresh review of its own diff. Work that ends in a report rather than a PR (research, a second look at a diff) goes to a subagent from this thread, not a new thread.

When the user has worked in a child thread outside a grilling round, read that thread, update the registry, and tell the thread the orchestrator is coordinating again.

## 4. Test with the user

Show the user each item's proof in the reply: the PR's screenshots or output, and one line on what the test environment couldn't show. Ask for "merge" or changes. The user tests by hand only that uncovered part.

A device or environment that holds one build at a time is a shared resource the orchestrator owns. Install one item's build when the user is ready to test it, following the project's `verify-<app>` skill for the install and the device setup, or tell its thread to. Say which item is on the device, and what you changed there and restored.

Give the user a **test card** for each hands-on test, in plain words:

- **Why**: the problem it solves, in one line.
- **Installed**: which item's build is on the device now.
- **Try**: where to go and what to tap, step by step.
- **Expect**: what the user sees when it works.

## 5. Merge

Merge a PR only after the user approves that PR ("lgtm", "merge"). Use `gh pr merge` with the repo's usual merge method, in the planned order. After each merge, send the rebase to the next approved PR in the order only, so each PR rebases once: what merged, rebase onto `origin/main`, which shared resources moved (renumber its ADR), rerun the checks, push with `--force-with-lease`, and report back. A PR still in test or review rebases when its turn comes.

When the user drops an item, close its PR with a one-line reason, keep the branch, and settle its thread with `t3_thread_organize`.

## Registry

Show it after launch, after each event, and whenever the user asks for status.

The user sees only the turn's **last message**: T3 folds everything written before a tool call into "Worked for …". So the last message, written after the final wait, stands alone: the registry, then every question for the user spelled out in full with its options and your recommendation, and every test card. Text from earlier in the turn reaches the user only by repeating it there, or with `send_to_user`.

| Item | Thread | PR | State |
|---|---|---|---|

Thread is the thread's `link`. State is one of: grilling (with the thread link and why), working, needs your test, needs your OK, merging, merged, closed. Under the table, list what waits on the user, each with its test card or its question.

## Done

Every item is merged or closed, and every child thread is settled. The final reply is the registry plus anything left for later.
