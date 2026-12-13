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

### Capacity

Before launching, measure what this machine can run at once, whatever the project is. On Dec 13, seven Chronotif threads each started their own Gradle build and Android emulator on the 31 GB PC, and two were killed for running out of memory. A web project hits the same wall with seven dev servers and seven test runs.

Two kinds of load matter:

- **Builds**: anything a child runs to completion: a compile, the test suite, typecheck, lint, a production bundle.
- **Test environments**: anything long-running a child tests against: an Android emulator, an iOS simulator, a dev server with hot reload, a local database or staging stack. The **orchestrator starts and owns these**. Children never start their own, even when the project's verify skill says each worktree does: the orchestrator's environments replace that step.

Steps:

1. Check `free -m` (the `available` column), `nproc`, what is already running (`adb devices`, `ss -ltnp` for dev servers) and model servers (`llama-server`, anything holding GPU memory). Never stop a model server: count its memory as taken.
2. Find the project's costs in its `verify-<app>` skill, AGENTS.md or memory. Without numbers there, measure one build (`/usr/bin/time -v <build>`, max resident size) or assume: Gradle or Xcode build 4 GB, Android emulator 4.5 GB, Node/Vite/Next build 1.5 GB, dev server 1 GB. Keep 4 GB free for the desktop.
3. **Environments**: start at most one per two items that need one, and never more than memory allows after one build slot. Use the project's own start command, run from a **stage**: a spare worktree of the base branch that you create (`git worktree add --detach <path> origin/main`). A dev server runs there with hot reload, so a child shows its code by loading its commit into the stage, not by starting a server. An emulator or simulator doesn't need a stage: the child builds in its own worktree and installs onto it. What to start, by kind of project:
   - **Web front end**: the dev server in each stage on its own port (`npm run dev -- --port 5174`, `vite --port 5174`). Children test it in a browser (preview tools, agent-browser) against the URL.
   - **Back end or full stack**: the stack in each stage with its own ports and name (`docker compose -p stage1 up -d`, a seeded local database per stage). Register the API URL.
   - **Android or iOS app**: emulators or simulators, booted with the project's own command. Register the serial or UDID.
   - **CLI or library**: usually nothing long-running. Register build slots only.
4. **Build slots**: `(available − environments' memory − 4 GB) ÷ one build's memory`, rounded down, at most `nproc ÷ 3`, at least 1.
5. Register both with `~/.agents/skills/orchestrate/scripts/slot setup <builds> <env>[=<stage>] …`. Examples: `slot setup 3 emulator-5554 emulator-5556`, `slot setup 2 http://localhost:5173=$HOME/prog/x/.stage-1 http://localhost:5174=$HOME/prog/x/.stage-2`. `slot status` shows who holds what.

Tell the user the numbers in one line ("2 dev servers, 3 build slots, 9 GB to spare") before launching. Builds over the limit queue by themselves through `slot build`, so launch every item at once. When no item needs a test environment, register build slots only.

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
- Read the project's AGENTS.md or CLAUDE.md first and follow it. Run the project's checks. When the project has a `verify-<app>` skill or a test environment (emulator, simulator, dev server, browser), prove the change there with screenshots or output, with test data shaped like what the real source sends.
- **Shared machine.** Write this into the brief with the real commands filled in. Run every build, test suite and full check through `~/.agents/skills/orchestrate/scripts/slot build <cmd>`, which waits for a free build slot. Never stop a shared process: the Gradle daemon, a dev server, a model server. Don't start an emulator, simulator or dev server of your own. When it's time to test:
  - `env=$(slot take)` waits for a free test environment and prints its id (an emulator serial, a URL).
  - Emulator or simulator: build in your worktree and install onto `$env`, through the project's verify tool where it takes a target (Chronotif: `EMU_SERIAL=$env emu.sh …`), otherwise with `adb -s $env` or `xcrun simctl … $env`.
  - Dev server: commit, then `slot load $env` checks your commit out in its stage, and the server reloads. If it says the lockfile changed, run the install in the stage it names. Test against the URL.
  - Undo any setting you changed on it, then `slot give $env` as soon as the screenshots are taken.
  - If it is down or misbehaving, give it back and tell the orchestrator (below). Don't restart it yourself.
- You may spawn subagents for big reads, research and reviews, per the Subagents section of your global CLAUDE.md. Code edits stay in this thread.
- File the PR with `file-pr`. The orchestrator owns merging, PR watching and installs on the user's device.
- **Grilling** happens here, with the user, before any build: the first round and any later one (a spike or the user's feedback reopening the design). Submit `grilling` before each round and `grilled` when it ends; the turns in between submit nothing.
- Every other question for the user goes through the orchestrator: submit `question` and stop. A design rethink is a grilling round; a single choice is a question.
- Finish by submitting `done`: PR link, head SHA, check results, decisions made, the proof (screenshots or output), what the test environment couldn't show, and a **test card** for that part.
- **Report back.** The orchestrator is thread `<its threadId>` in environment `<its environmentId>`. Every time you call `t3_submit_output`, and when a shared test environment is down, call `t3_thread_send` to the orchestrator right after, with `mode: "auto"` and a one-line message: `<title>: <status>. <summary in one line>`. Never pass an `outputSchema` on that send. This ping is the only thing that wakes the orchestrator, so never skip it.

Get this thread's own `threadId` from `t3_thread_list` (`currentThreadId`) and its `environmentId` from `t3_thread_read` on it, and put both in every brief.

Done when every item has a running thread. Reply with the **registry** as the turn's last message and end the turn.

## 3. Route

Launched threads are top-level, so T3 doesn't wake this thread when one finishes. The children's pings do: each one arrives as a new message in this thread. So end a turn whenever there's nothing left to do. Don't sit in `t3_thread_wait` loops. On Dec 13 the orchestrator ended its turn with three approved PRs still finishing, and they sat done for two hours until the user typed "status".

When a ping arrives:

- Call `t3_thread_wait` with `untilOutput: true` on the thread that pinged. The report is already there, so it returns at once.
- If several pings arrive together, handle each one.
- A test-environment ping: check it with `slot status` (and `adb devices`, `curl -I <url>` or the like), restart it with the project's start command from its stage, `slot clear` its lock if the holder's thread is gone, and tell the thread to `slot take` again.
- If a ping names a report you can't find, read the thread's latest message with `t3_thread_read`.

Act on the report's `status`:
- `grilling`: tell the user which thread wants them, why, and its link. State "grilling".
- `grilled`: note the decisions in the registry. State "working".
- `question`: put it to the user in full in the reply. When they answer, send the answer word for word.
- `done`: check it (below).

Every `t3_thread_send` to an item (a fix, a rebase, feedback) passes the same `outputSchema` and ends with "submit your report, then ping the orchestrator". When the user asks where things stand, read each thread's latest message with `t3_thread_read` and `slot status`, and answer with the registry.

Once the last item that needs a test environment has its proof, free the machine: stop the environments you started, remove the stage worktrees, and clear the slots (`rm -rf ~/.local/state/orchestrate`).

Each item keeps one thread for life. Send every follow-up for an item to its thread with `t3_thread_send` (`mode: "auto"`): user feedback, a fix, a rebase, a design change. Read the thread's latest message first so the send fits its current state. Quote the user's feedback word for word, and add the facts the thread can't see, such as what merged or which build is on the device. Pass on only what the user said: when a reply could mean either build or drop, ask the user one question first.

When a report arrives, check it before it reaches the user. Read the diff with `gh pr diff <url>`, confirm it meets the item's goal and stays in scope, and confirm the checks pass. Then run a fresh-eyes review subagent on the diff, briefed with the item's goal and the code, without your own read. Send any gap back to the thread. An item reaches "needs your OK" only with its diff read and reviewed.

A send can ask a thread to fan out subagents for its next step: a big read, a parallel sweep, or a fresh review of its own diff. Work that ends in a report rather than a PR (research, a second look at a diff) goes to a subagent from this thread, not a new thread.

When the user has worked in a child thread outside a grilling round, read that thread, update the registry, and tell the thread the orchestrator is coordinating again.

## 4. Test with the user

**Test it yourself first.** Before any test card reaches the user, run every step the test environment can run (emulator, simulator, browser against the dev server): typing, tapping, network calls, settings, offline mode. Do it from this thread or have the item's thread do it, with screenshots as proof. A test card for the user holds only what truly needs their own device or eyes (real hardware, a feel or look judgment, their accounts), and says in one line why. "The phone is disconnected" is never a reason to wait when the test environment can run the test. On Dec 11 the orchestrator handed the user a seven-query Search test card that the emulator could run, and the user had to say "you can just test it yourself".

Each item's proof (the PR's screenshots or output) goes in Your move as a link, with one line on what the test environment couldn't show. Ask for "merge" or changes. The user tests by hand only that uncovered part.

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

The registry is the fixed block that ends **every** turn of this thread, and the turn's last message holds nothing else.

The user sees only that last message: T3 folds everything written before a tool call into "Worked for …". A question or answer written mid-turn is lost to them. So write the registry after the final wait, and put every question, answer and test card inside it. On Dec 11 an A/B/C question was written mid-turn, and the last message said only "I'll pass your answer on": the user couldn't tell what was asked.

```
**Status**
- #184 Blink fix: CI fixing flaky tests, merges itself when green
- #181 Live crypto: waiting on you

**Your move**
#181: when Binance is unreachable, how old can a saved live price be?
A (recommended): use whichever is newer, show its time
B: keep 1 hour
C: other
```

- **Status**: one line per item: its PR number or name, what is happening, and who it waits on. Link the PR and the thread (`link`) once per item. States: grilling (with why), working, needs your test, needs your OK, merging, merged, closed.
- **Your move**: exactly one thing: a question with lettered options and your recommendation, a test card, a grilling thread to open, or "Nothing, I'll ping you."
- **One thing at a time.** When several items wait on the user, ask the most urgent and list the rest as "Next: …" in one line.
- **When the user asked something**, answer it in plain words in two or three sentences, inside the turn's last message, right above Status.
- **Details only on request**: what each fix changed, review findings, diffs, SHAs, CI job names. Hold them for when the user asks "what changed?".

## Done

Every item is merged or closed, and every child thread is settled. The final reply is the registry plus anything left for later.
