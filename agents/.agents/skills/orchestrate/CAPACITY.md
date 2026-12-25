# Capacity

You start and own the test environments; delegates borrow them through `scripts/slot` (run it without arguments for its commands).

| | **Light**: web, back end, CLI | **Heavy**: Android, iOS |
| --- | --- | --- |
| Environments | one per item that builds UI or an API, up to 4 | one emulator on the whole machine |
| Build slots | 4 | 1 or 2 |
| One build | 1.5 GB | 4 GB |
| One environment | 1.5 GB | 4.5 GB |

A project's own measured numbers replace these.

1. **Check the fit.** From `available` in `free -m`, take 4 GB for the desktop, 0.6 GB per agent, the environments and the builds. If it doesn't fit, cut build slots first, then environments (both down to 1), then agents. Leave model servers (`llama-server`) running; `available` already excludes their memory.
2. **Start the environments** with the project's own command.
   - **Web or back end**: from a **stage**, a spare worktree (`git worktree add --detach <path> origin/main`), each with its own port or stack name and its own local database.
   - **Android**: AVD `chronotif36`, or `chronotif37` when an item needs Android 17. Reuse one that is already running.
   - **iOS**: a simulator, by UDID.
3. **Register them**: `slot setup 4 http://localhost:5174=$HOME/prog/x-stage-1`, or `slot setup 1 emulator-5554`.
4. **Tell the user** in the turn's last message, in one line: "9 agents, 2 dev servers, 4 build slots, 5 GB to spare".
5. **With every wave**, check the fit again and adjust with `slot builds` and `slot add`. `setup` would drop the locks delegates hold.

`slot build` also waits, up to 5 minutes, until 4 GB of RAM is free, because other runs and threads outside this one use memory too. For a light build, lower it: `SLOT_MIN_FREE_MB=1500 slot build …`.

When two copies of one command would collide (Playwright on a fixed port), brief it as `slot build --only e2e <cmd>` instead of cutting slots.

**A delegate is blocked on an environment**: check `slot status`, restart the environment, `slot clear` a lock whose holder is gone, then send the delegate on.

**When the last proof is in**: stop what you started, remove the stages, and `rm -rf ~/.local/state/orchestrate`.
