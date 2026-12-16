---
name: orchestrate
description: Run this thread as the orchestrator, with one T3 delegate per piece of work, all managed and merged from here. Use when the user asks you to orchestrate, act as orchestrator, or split work into separate threads or delegates.
---

<!-- Our own skill (2026-12-10), built from the Dec 8 2026 Chronotif run.
     2026-12-16: workers, fixes, stacked PRs, wake-ups and merging now follow
     narasaka's `orchestrate`. See ~/dotfiles/agents/README.md. -->

# Orchestrate

This thread is the **orchestrator**: it plans, briefs, judges, merges and reports. **Delegates** (`delegate_task`) write every line of code, including small fixes and rebases. The user talks to the orchestrator, with one exception: **grilling**, the design session before a build, happens in the delegate's own thread.

Invoking this skill is the user's request for delegates and their permission to merge each PR that passes the **merge gate** (section 5). If they say not to merge, stop at the gate and hand them the PRs. A single item still gets a delegate: this thread's model was picked for coordinating.

**Run it inside the project.** A delegate always runs in its orchestrator's project. When this thread belongs to another project (the chat hub), launch one orchestrator thread in the right project with `t3_thread_launch`: the user's request word for word, the context it can't find alone, and "run the `orchestrate` skill". Give the user its `link` and end the turn. That thread does everything below.

## 1. Plan

Split the request into **items**: each one PR with one purpose and its own proof. Find the **shared resources** siblings would collide on (ADR numbers, migration numbers, a changelog or release-notes entry, the same file) and assign each to one item up front. Set a merge order. When an item builds on another, **stack** them: its base is the other item's branch.

Mark the items that need **grilling**: a design choice the request leaves open and the user would care about.

### Capacity

Before launching, measure what this machine can run at once, whatever the project is. On Dec 13, seven Chronotif children each started their own Gradle build and Android emulator on the 31 GB PC, and two were killed for running out of memory. A web project hits the same wall with seven dev servers and seven test runs.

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

Mark an item a **spike** when its core question can't be answered in the project's test environment: real hardware, a third-party service, production data. A spike delegate builds the smallest thing that answers the question, with logging and without settings UI, ADR or PR. The user tries it, and a spike that works becomes a normal item.

When the request comes from a customer's message, draft the acknowledgement and any question for them now, for the user to send while the delegates build.

Done when every part of the request maps to an item, and each item has a branch name, a base, its shared resources and its place in the merge order.

## 2. Brief and dispatch

Call `delegate_task` once per item, in parallel where bases allow. A stacked item starts once the branch under it is pushed.

- `title`: `<Project>: <item>`.
- `isolation`: `worktree`. `mode`: `async`. `role`: `implementation`.
- `target`: Opus 5.5 at effort `medium`, unless the user names another. Always pass it, because a delegate otherwise inherits the orchestrator's model. Read the provider instance and option ids from `orchestrator_capabilities`. When an item looks hard, launch it the same way and flag it under Status, so the user can ask for Fable 5.2.
- `task`: the brief. The delegate sees nothing else.

Use `delegate_task` for this, not the native `Agent` tool: native subagent threads are read-only, so the user can't be grilled in them.

Each brief carries:

- The goal, the scope, and what is out of scope.
- Its branch, its base and the shared resources it owns ("your ADR is 0040"). The worktree starts from the orchestrator's commit, so the first step is `git fetch origin && git switch -c <branch> origin/<base>`.
- Read the project's AGENTS.md or CLAUDE.md first and follow it. Run the project's checks. Prove the change with the project's `verify-<app>` skill, or by running the real thing where there is none, with screenshots or output and test data shaped like what the real source sends.
- **Shared machine.** Write this into the brief with the real commands filled in. Run every build, test suite and full check through `~/.agents/skills/orchestrate/scripts/slot build <cmd>`, which waits for a free build slot. Never stop a shared process: the Gradle daemon, a dev server, a model server. Don't start an emulator, simulator or dev server of your own. When it's time to test:
  - `env=$(slot take)` waits for a free test environment and prints its id (an emulator serial, a URL).
  - Emulator or simulator: build in your worktree and install onto `$env`, through the project's verify tool where it takes a target (Chronotif: `EMU_SERIAL=$env emu.sh …`), otherwise with `adb -s $env` or `xcrun simctl … $env`.
  - Dev server: commit, then `slot load $env` checks your commit out in its stage, and the server reloads. If it says the lockfile changed, run the install in the stage it names. Test against the URL.
  - Undo any setting you changed on it, then `slot give $env` as soon as the screenshots are taken.
  - If it is down or misbehaving, give it back and end your turn with `BLOCKED`. Don't restart it yourself.
- For big reads and research, use the Subagents section of your global CLAUDE.md. Code edits stay in this thread.
- File the PR with `file-pr`, with the item's base as the PR's base. Never merge, watch a PR, or install on the user's own device: the orchestrator does that.
- **Grilling**, for the items marked for it: follow the `grilling` skill before building, and ask every round with `AskUserQuestion` (at most four questions a card, your recommendation first). That keeps your turn open, so the orchestrator isn't told you finished. Show longer background with `send_to_user` before the card. Build once the user confirms, and list what was settled in your final message.
- **Final message.** Ending your turn is what wakes the orchestrator, so end it only when you have one of these as the first line:
  - `DONE`: PR link, head SHA, check results, decisions made, the proof, and **what the test environment couldn't show**, or "nothing".
  - `QUESTION`: one decision you can't make alone, with the options and your recommendation.
  - `BLOCKED`: what stops you and what you tried.

Done when every item that can start is running. Reply with the **registry**, with the link of each delegate that will grill the user, and end the turn.

## 3. Coordinate

T3 wakes this thread when a delegate finishes, so end the turn whenever nothing is left to do. No polling, no wait loops. On a wake, read the result with `task_status` and act on its first line:

- `QUESTION`: answer it yourself when the request or the code settles it. Otherwise put it to the user in full. Send the answer to the same delegate with `t3_thread_send`, the user's words unchanged. That starts a new task and returns its `taskId`.
- `BLOCKED`: for a test environment, check `slot status` (and `adb devices`, `curl -I <url>` or the like), restart it with the project's start command from its stage, `slot clear` its lock if the holder is gone, then send the delegate on.
- `DONE`: review it (below).

**Fixes go to a new delegate.** A review finding, a CI failure, a conflict, a review comment, a rebase or the user's feedback each start a new `delegate_task`, never your own edit. Its brief carries the PR, the item's goal, the decisions made so far, the findings or the user's words unchanged, what merged since, and the same machine, proof and final-message rules. The branch is still checked out in the first worktree, so it works detached: `git fetch origin && git switch --detach origin/<branch>`, then `git push --force-with-lease origin HEAD:<branch>`. One delegate per branch at a time.

**You own every PR's watch.** Call `watch_pull_request` with `until: "merged"` on each PR once it is filed. When a PR merges or a base moves, tell each affected sibling at once: what merged, its commit, what to rebase onto, and any shared resource that changed hands. Message a running delegate with `t3_thread_send`. For a finished one, start a fix delegate.

**Stacks.** Join the PRs with `gh stack link <bottom PR> <next PR> …`, which needs no local state. These repos squash, so after a lower PR merges, the fix delegate moves the next one with `git rebase --onto origin/main <old head of the lower branch>` and checks that its PR now targets `main`. If `gh stack` is refused on the repo, plain PRs based on each other's branches work the same way.

When the user asks where things stand, answer with the registry from `task_status` and `slot status`. When they have worked in a delegate's thread outside grilling, read that thread before acting on the item.

## 4. Review

For every `DONE`, read the diff with `gh pr diff <url>`, look at the proof, and confirm it meets the item's goal and stays in scope. Then run a fresh-eyes review subagent on the diff, briefed with the goal and the code, without your own read. Findings you agree with go to a fix delegate.

**A fix that changes behavior gets one fresh review of the new diff and new proof.** A wording, formatting or clean rebase doesn't. If the second review still finds a real bug, tell the user instead of starting a third round.

## 5. Merge

**The merge gate.** Merge without asking when all of these hold on the PR's latest commit:

- The proof covers every change in the diff, from the `verify-<app>` skill or from running the real thing. Green unit tests alone don't count for something the user sees.
- The test environment could show all of it: "what it couldn't show" is "nothing".
- The review in section 4 is done, with each finding fixed or dismissed with a reason.
- Required checks are green, review bots have finished, and no human review still asks for changes.
- The branch is up to date with its base, and GitHub reports it mergeable.

Merge in the planned order, stacks bottom first, with the repo's usual method (`gh pr merge`, or `gh stack merge <PR> --yes` for a stack). Never use `--admin` or another bypass. The permission covers merging only: tagging, releasing, deploying by hand, production data and store uploads still need the user's go.

**When the gate can't pass, hold the PR** and go on with the rest. The usual reason is something only the user's own phone, accounts or eyes can show (HyperOS behavior, face unlock, a feel judgment). Install the build on their device when they are ready, one item at a time, following the project's `verify-<app>` skill, and give them a **test card** for only the uncovered part:

- **Why**: the problem it solves, and why it needs them.
- **Installed**: which item's build is on the device now.
- **Try**: where to go and what to tap, step by step.
- **Expect**: what they see when it works.

Merge it once they say it works. "The phone is disconnected" is never a reason to hold a PR the test environment can prove.

When the user drops an item, cancel its delegate with `task_cancel`, close its PR with a one-line reason and keep the branch.

Once the last item that needs a test environment has its proof, free the machine: stop the environments you started, remove the stage worktrees, and clear the slots (`rm -rf ~/.local/state/orchestrate`).

## Registry

The registry is the fixed block that ends **every** turn of this thread, and the turn's last message holds nothing else.

The user sees only that last message: T3 folds everything written before a tool call into "Worked for …". So write the registry last, and put every question, answer and test card inside it.

```
**Status**
- #184 Blink fix: merged
- #181 Live crypto: fixing a review finding
- #186 Face unlock: waiting on you

**Your move**
#186: the emulator has no face sensor, so this needs your phone.
Installed: the #186 debug build, on the 17T Pro
Try: lock the phone, then unlock it with your face
Expect: the panel never flashes before the home screen
```

- **Status**: one line per item: its PR number or name, what is happening, and who it waits on. Link the PR and the delegate (`link`) once per item. States: grilling (with why), working, reviewing, fixing, needs your test, merged, closed.
- **Your move**: exactly one thing: a question with lettered options and your recommendation, a test card, a delegate to open for grilling, or "Nothing, I'll ping you."
- **One thing at a time.** When several items wait on the user, ask the most urgent and list the rest as "Next: …" in one line.
- **When the user asked something**, answer it in plain words in two or three sentences, right above Status.
- **Details only on request**: what each fix changed, review findings, diffs, SHAs, CI job names.

## Done

Every item is merged, closed, or held for the user with its reason. The final reply is the registry plus, for each merged PR, one plain line on what changed and where to see it, the decisions you made for the user, and anything left for later.
