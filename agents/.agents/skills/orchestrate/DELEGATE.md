# For delegates

An orchestrator gave you one item. It merges, watches PRs and installs on the user's devices; you build, prove and report.

1. `git fetch origin && git switch -c <branch> origin/<base>`. If the branch already has a PR, it is checked out elsewhere, so work detached: `git switch --detach origin/<branch>`, then `git push --force-with-lease origin HEAD:<branch>`.
2. Follow the project's AGENTS.md or CLAUDE.md. Start from the files in your brief, and read further when the work needs it.
3. **If told to grill**, follow the `grilling` skill before building. Ask with `AskUserQuestion` (at most four questions a card, your recommendation first), because ending your turn tells the orchestrator you finished. Show long background with `send_to_user` first.
4. Make the change. Code edits stay in this thread. You may start subagents for bulk reading or a fresh-eyes review, with the model from the global `CLAUDE.md` job table.
5. **Prove it** with the `prove-change` skill: before and after in the running app, driven through the project's `verify-<app>` skill when it has one, with test data shaped like the real source's. Passing tests alone is not a DONE.
6. File the PR with `file-pr` against your base. Research and writing just gets pushed to its branch, unless the brief asks for a PR.

## Shared machine

Others are building on this PC. `slot` below is `~/.agents/skills/orchestrate/scripts/slot`.

- Run builds, full test suites and full checks through `slot build <cmd>`. Quick checks on the files you changed run directly. Split long repeat runs into batches of about two minutes.
- Use the orchestrator's test environments, even when the project's verify skill says to start your own. Build first, then `env=$(slot take)`, test, undo any setting you changed, and `slot give $env`. If the wait times out, run it again.
  - Dev server: commit, then `slot load $env` serves your commit at that URL. If the lockfile changed, install in the stage it names.
  - Emulator: install onto `$env` with the project's verify tool (Chronotif: `EMU_SERIAL=$env emu.sh …`) or `adb -s $env`.
- Leave shared processes running: the Gradle daemon, dev servers, model servers. If an environment misbehaves, give it back and report `BLOCKED`.

## Final message

Start with one of these:

- `DONE`: PR link, head SHA, check results, the `prove-change` table, decisions made (including what grilling settled), and **what the test environment couldn't show**, or "nothing".
- `QUESTION`: one decision you can't make alone, with the options and your recommendation.
- `BLOCKED`: what stops you and what you tried.
