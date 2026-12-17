---
name: orchestrate
description: Run this thread as the orchestrator, with one T3 delegate per piece of work, all managed and merged from here. Use when the user asks you to orchestrate, act as orchestrator, or split work into separate threads or delegates.
---

<!-- Our own skill (2026-12-10), built from the Dec 8 2026 Chronotif run.
     2026-12-16: workers, fixes, stacked PRs, wake-ups and merging now follow
     narasaka's `orchestrate`.
     2026-12-17: web runs no longer get Android's limits; samples first, small
     fixes go back to the same delegate, slots resized per wave, quiet while a
     question waits; fewest delegates by default, models from the global
     CLAUDE.md; run file for compaction, one full read per diff, briefs that
     name sections. See ~/dotfiles/agents/README.md. -->

# Orchestrate

This thread is the **orchestrator**: it plans, briefs, judges, merges and reports. **Delegates** (`delegate_task`) write every line of code, including small fixes and rebases. The user talks to the orchestrator, with one exception: **grilling**, the design session before a build, happens in the delegate's own thread.

Invoking this skill is the user's request for delegates and their permission to merge each PR that passes the **merge gate** (section 5). If they say not to merge, stop at the gate and hand them the PRs. A single item still gets a delegate: this thread's model was picked for coordinating.

**Run it inside the project.** A delegate always runs in its orchestrator's project. When this thread belongs to another project (the chat hub), launch one orchestrator thread in the right project with `t3_thread_launch`: the user's request word for word, the context it can't find alone, and "run the `orchestrate` skill". Give the user its `link` and end the turn. That thread does everything below.

## 1. Plan

Split the request into **items**: each one PR with one purpose and its own proof, or one piece of research or drafting with its file pushed to a branch. Find the **shared resources** siblings would collide on (ADR numbers, migration numbers, a changelog or release-notes entry, the same file) and assign each to one item up front. Set a merge order. When an item builds on another, **stack** them: its base is the other item's branch.

Mark the items that need **grilling**: a design choice the request leaves open and the user would care about.

### Sample first

When an item makes many of one kind of thing (screens, questions, lines of copy, endpoints, migrated files), or sets a style that other items will copy, what the user thinks of the first few decides all the rest. Split it in two:

1. **The sample**: about three pieces, finished the way they will ship and chosen to differ from each other. Put them in front of the user as they will be used: the text in full, a screenshot or a running page.
2. **The full set**: starts once the user approves the sample. Every brief for it quotes the approved pieces as the example to match, with the user's comments on the rejected ones word for word.

Research, data and shared code that hold whatever the user says about the sample start right away. Skip the sample when the project already has an approved example, and quote that one in the briefs.

### How many delegates

**Use the fewest delegates that still give each piece of work proper attention.** Every new delegate pays to learn the project from nothing, which on Dec 17 was the largest part of a $128 run.

- **Group similar work.** Pieces that follow one pattern or touch the same files are one item, done one after another by one delegate. It keeps what it learned, and nothing has to be joined afterwards.
- **Split** when the pieces need different knowledge, different models or separate PRs, or when one delegate would have to hold too much to do them well.
- **Independent items run side by side**, as far as Capacity allows. An item that would be built on a guess, including a full set whose sample isn't approved yet, waits, and Status says what for.
- **Go wide** (one delegate per piece, with research and drafts started ahead of approvals) when the user says speed matters more than usage. If that means building ahead of an unapproved sample, tell them what may have to be redone.

Ask for as much research and checking as the decision needs, and say in the brief where to stop.

### Capacity

Memory and CPU limit **builds** (anything run to completion: a compile, the full test suite, typecheck, a production bundle) and **test environments** (anything long-running to test against: a dev server, a local stack, an emulator). The **orchestrator starts and owns the environments**. Children never start their own, even when the project's verify skill says each worktree does: the orchestrator's environments replace that step.

First pick the run's weight:

| | **Light**: web, back end, CLI, library, content | **Heavy**: Android, iOS |
| --- | --- | --- |
| Environments | one per item that builds UI or an API, up to 4 | one emulator on the whole machine, shared in turn |
| Build slots | 4, fewer only when memory is short | 1 or 2 |
| One build | 1.5 GB | 4 GB (Gradle) |
| One environment | 1.5 GB (dev server) | 4.5 GB (emulator) |

A project's own measured numbers, in its `verify-<app>` skill or AGENTS.md, replace these.

1. **Check the fit.** From `available` in `free -m`, take 4 GB for the desktop, 0.6 GB per agent, the environments and the build slots. When it doesn't fit, cut build slots first (down to 1), then environments (down to 1), and agents last. Never stop a model server (`llama-server`) to make room; `available` already leaves its memory out.
2. **Start the environments** with the project's own start command.
   - **Web or back end**: each runs from a **stage**, a spare worktree of the base branch (`git worktree add --detach <path> origin/main`), on its own port (`vite --port 5174`) or stack name (`docker compose -p stage1 up -d`) with its own local database. A child shows its code by loading its commit into the stage, and hot reload does the rest.
   - **Android**: no stage, since the child installs its own build. Use AVD `chronotif36` (Android 16), or `chronotif37` (Android 17) when an item needs it, switching once the current one is free. If one is already running, register that one. On Dec 13, seven children each with their own Gradle build and emulator ran this PC out of memory.
   - **iOS**: a simulator, also without a stage. Register its UDID.
   - **CLI, library or content**: none.
3. **Register them** with `~/.agents/skills/orchestrate/scripts/slot setup <builds> <env>[=<stage>] …`, such as `slot setup 4 http://localhost:5174=$HOME/prog/x-stage-1 http://localhost:5175=$HOME/prog/x-stage-2` or `slot setup 1 emulator-5554`.
4. **Resize with every wave.** Each time you launch more delegates, run `slot status` and check the fit again with the new number of agents. Then set the result with `slot builds <n>` and `slot add <env>=<stage>`, which keep the locks children hold (`setup` drops them).

**A fixed port or shared file limits one command, not the run.** When two copies of a command would collide (Playwright on port 4173), keep the build slots and put `slot build --only e2e <cmd>` in the briefs for that command. Only copies of it then wait for each other.

Tell the user the numbers in one line ("9 agents, 2 dev servers, 4 build slots, 5 GB to spare") before launching.

Mark an item a **spike** when its core question can't be answered in the project's test environment: real hardware, a third-party service, production data. A spike delegate builds the smallest thing that answers the question, with logging and without settings UI, ADR or PR. The user tries it, and a spike that works becomes a normal item.

When the request comes from a customer's message, draft the acknowledgement and any question for them now, for the user to send while the delegates build.

### Run file

This thread gets compacted: T3 can shrink it while it sits idle, and a summary loses exact words. Keep what must survive in `~/.local/state/orchestrate-runs/<project>-<date>-<topic>.md`:

- the request and every decision of the user, in their words
- each item: branch, base, PR, delegate thread id, shared resources, state, and its place in the merge order
- approved samples (by path), and review findings dismissed, with the reason

Update it in the same turn something in it changes. After a compaction, read it before acting; where it and the summary differ, the file is right.

Done when every part of the request maps to an item, each item has a branch name, a base, its shared resources and its place in the merge order, and the run file holds all of it.

## 2. Brief and dispatch

Call `delegate_task` once per item, in parallel where bases allow. A stacked item starts once the branch under it is pushed.

- `title`: `<Project>: <item>`.
- `isolation`: `worktree`. `mode`: `async`. `role`: `implementation`, or `research` for a research item.
- `target`: the model from the job table in the global `CLAUDE.md` (Subagents), at effort `medium`, unless the user names another. Always pass it, because a delegate otherwise inherits the orchestrator's model. An item that mixes jobs gets the model its hardest part needs. Read the provider instance and option ids from `orchestrator_capabilities`. When an item looks hard, launch it on Opus and flag it under Status, so the user can ask for Fable 5.2.
- `task`: the brief. The delegate sees nothing else.

Use `delegate_task` for this, not the native `Agent` tool: native subagent threads are read-only, so the user can't be grilled in them.

Each brief carries:

- The goal, the scope, and what is out of scope.
- Its branch, its base and the shared resources it owns ("your ADR is 0040"). The worktree starts from the orchestrator's commit, so the first step is `git fetch origin && git switch -c <branch> origin/<base>`.
- **What to read**: the files this item needs, with the section or line range for anything long ("`docs/modules/tap-first.md`, the Attention module"), and what each is for. Pass on what you already know that it would otherwise dig for: where the code lives, the pattern to copy, what an earlier delegate found. Ask for a long document in full only when the item changes or depends on all of it. The list is a starting point: the delegate reads further when the work needs it.
- Read the project's AGENTS.md or CLAUDE.md first and follow it. Run the project's checks. Prove the change with the project's `verify-<app>` skill, or by running the real thing where there is none, with screenshots or output and test data shaped like what the real source sends.
- **Shared machine.** Write this into the brief with the real commands filled in. Run every build, full test suite and full check through `~/.agents/skills/orchestrate/scripts/slot build <cmd>`, which waits for a free build slot. Quick checks (one test file, lint or format on the files you changed) run directly, without a slot. A long run, such as repeating a test to catch a flaky one, goes in batches of about two minutes with a separate `slot build` for each, so others get a turn in between. Never stop a shared process: the Gradle daemon, a dev server, a model server. Don't start an emulator, simulator or dev server of your own. When it's time to test:
  - `env=$(slot take)` waits its turn for a free test environment and prints its id (an emulator serial, a URL). Finish the build first, so you hold the environment only while testing. If your shell's time limit cuts the wait short, run it again: waiting is normal, not `BLOCKED`.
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

A research or drafting item gets a shorter brief: the goal, the sources, the file to write, its branch and the final message. Leave out the shared machine, proof and PR parts.

Done when every item that can start is running, and each one that isn't has a named blocker. Reply with the **registry**, with the link of each delegate that will grill the user, and end the turn.

## 3. Coordinate

T3 wakes this thread when a delegate finishes, so end the turn whenever nothing is left to do. No polling, no wait loops. On a wake, read the result with `task_status` and act on its first line:

- `QUESTION`: answer it yourself when the request or the code settles it. Otherwise put it to the user in full. Send the answer to the same delegate with `t3_thread_send`, the user's words unchanged. That starts a new task and returns its `taskId`.
- `BLOCKED`: for a test environment, check `slot status` (and `adb devices`, `curl -I <url>` or the like), restart it with the project's start command from its stage, `slot clear` its lock if the holder is gone, then send the delegate on.
- `DONE`: review it (below), then launch whatever it unblocked.

**Fixes go to a fix delegate**, never your own edit: a review finding, a CI failure, a conflict, a review comment, a rebase or the user's feedback. Collect the fixes that are ready for one branch and send them as one batch. Who gets it:

- **The delegate that last worked on the branch**, when it finished less than an hour ago and the batch stays within the files it worked on. Its context is still cached, so it skips reading the project again. Send the batch with `t3_thread_send`. It already has the brief, so write only the findings or the user's words unchanged, what merged since, `git fetch` and the branch's current head to start from, the checks to rerun and the same final-message rules.
- **A new `delegate_task`** otherwise, and when the last one got the same fix wrong once. Its brief carries the PR, the item's goal, the decisions made so far, the findings or the user's words unchanged, what merged since, and the same machine, proof and final-message rules. The branch is still checked out in the first worktree, so it works detached: `git fetch origin && git switch --detach origin/<branch>`, then `git push --force-with-lease origin HEAD:<branch>`.

One delegate per branch at a time. Reviews always get fresh eyes (section 4).

**You own every PR's watch.** Call `watch_pull_request` with `until: "merged"` on each PR once it is filed. When a PR merges or a base moves, tell each affected sibling at once: what merged, its commit, what to rebase onto, and any shared resource that changed hands. Message a running delegate with `t3_thread_send`. For a finished one, use a fix delegate.

**Stacks.** Join the PRs with `gh stack link <bottom PR> <next PR> …`, which needs no local state. These repos squash, so after a lower PR merges, the fix delegate moves the next one with `git rebase --onto origin/main <old head of the lower branch>` and checks that its PR now targets `main`. If `gh stack` is refused on the repo, plain PRs based on each other's branches work the same way.

When the user asks where things stand, answer with the registry from `task_status` and `slot status`. When they have worked in a delegate's thread outside grilling, read that thread before acting on the item.

## 4. Review

Each diff gets one full read, by a fresh-eyes review subagent. For every `DONE`:

1. List the changed files (`gh pr diff <url> --name-only`) and look at the proof. Confirm they meet the item's goal and stay in scope.
2. Run the review subagent on the diff, briefed with the goal, the scope and the code, without your own opinion. It returns each finding with its file, line and failure case, and names any part it couldn't judge.
3. Open only the hunks behind a finding, a part it couldn't judge, or a file you didn't expect in step 1. Findings you agree with go to a fix delegate.

**Read the full diff yourself as well** when it touches accounts, sign-in, payments, saved data or migrations, or code that other items build on.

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

Once the last item that needs a test environment has its proof, free the machine: stop the environments you started, remove the stage worktrees, and clear the slots (`rm -rf ~/.local/state/orchestrate`). The run file is in `orchestrate-runs`, so it stays.

## Registry

The registry is the fixed block that ends every turn of this thread, except the quiet turns below, and the turn's last message holds nothing else.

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
- **Quiet turns.** A wake that leaves the user's decision as it was (a delegate finished other work, a check passed, a bot commented) ends with one plain line and no registry: "Search filters are built. My question about #12 still stands." Send a new registry when the pending question changes or is settled, something new needs the user, or a piece they were waiting for is ready. Keep the pending question's letters and meaning the same until it is answered, because their reply may cross with your message. When a reply quotes an older message, it answers that message's question.
- **When the user asked something**, answer it in plain words in two or three sentences, right above Status.
- **Details only on request**: what each fix changed, review findings, diffs, SHAs, CI job names.

## Done

Every item is merged, closed, or held for the user with its reason. The final reply is the registry plus, for each merged PR, one plain line on what changed and where to see it, the decisions you made for the user, and anything left for later.
