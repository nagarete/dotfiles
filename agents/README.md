# Agent skills

Skills live in `.agents/skills/` and reach the agents through two links:

```
~/.claude/skills/<name>  ->  ../../.agents/skills/<name>
~/.agents/skills/<name>  ->  ../../dotfiles/agents/.agents/skills/<name>
```

On a fresh machine `install.sh` (`stow */`) links `~/.agents` itself, so only
the `~/.claude/skills` links are missing. On this machine `~/.agents/skills` is
a real folder that also holds links to tool-managed skills (see below), so each
skill is linked on its own. This loop handles both cases and only creates links
that are missing:

```sh
mkdir -p ~/.claude/skills
for s in ~/dotfiles/agents/.agents/skills/*/; do
  n=$(basename "$s")
  [ -e ~/.agents/skills/"$n" ] || ln -s "../../dotfiles/agents/.agents/skills/$n" ~/.agents/skills/"$n"
  [ -e ~/.claude/skills/"$n" ] || ln -s "../../.agents/skills/$n" ~/.claude/skills/"$n"
done
```

`upstream/` is ignored by stow (see `.stowrc`), so it is only stored here, never
linked into `~`. It holds untouched copies of every skill we changed, and the
MIT licenses of the repos we copied from (`upstream/LICENSES/`).

The live global `CLAUDE.md` is `/mnt/kurapika/claude-hub/global-CLAUDE.md`,
linked to `~/.claude/CLAUDE.md`. `~/dotfiles/claude/.claude/CLAUDE.md` is a
backup copy (see the last section).

## What's tracked here

| Skills | Source | Our changes |
| --- | --- | --- |
| `orchestrate` | Ours (2026-12-10) | See below |
| `teach-lite` | Ours (2026-12-14), a chat-only cut of `teach` | Recaps a thread, PR or diff in plain words, ends with one check question, runs `unslop` before sending |
| `student-test-pack` | Ours (2026-12-16) | Printable answer keys, study guides and practice papers; `scripts/build-pdf.sh` builds the PDFs and page images |
| `install-android-locally` | Ours (2026-10-26, for Codex), rewritten for Claude 2026-12-16 | Adds wireless debugging and an after-install report |
| `dotenvx`, `leaving-pr-comments`, `modernize`, `screenshots`, `takeover`, `weigh-comments` | [narasaka/skills](https://github.com/narasaka/skills) `af84c86` (`screenshots` synced to `db0f038` on 2026-12-18) (mostly adapted from Theo's [tstack](https://github.com/t3dotgg/tstack)) | `takeover`: watches PRs with T3's `watch_pull_request` instead of the removed `babysit-pr`. `weigh-comments`: a follow-up is an issue in the repo's tracker, because the `ticket` skill it named is removed (2026-12-18; original in `upstream/narasaka-skills/weigh-comments`) |
| `file-pr` | narasaka/skills `af84c86` | Verification section from tstack `1a1d7b0`; watches PRs with `watch_pull_request`; one concern per PR with the diff size explained, and before/after for visible changes (2026-12-16) |
| `prove-change` | Ours (2026-12-18) | Before and after in the running app (screenshots via `screenshots`, requests, rows or output) before a change counts as done; a table that marks each behavior `tried in app` or `tests only`. Used by `orchestrate`, `file-pr` and the global CLAUDE.md |
| `catch-up` | tstack `1a1d7b0` | Drop waits for the user's go: it reports the verdict first, then closes, comments and settles (2026-12-18). The rebase and the summary still run on their own |
| `create-verification-skill`, `maintain-verification-skill` | [cursor/plugins pstack](https://github.com/cursor/plugins/tree/main/pstack) `e8c120c` | Project skills go in `.claude/skills/`; phones and emulators are driven through T3's device tools |
| `unslop` | cursor/plugins pstack (older version) | Auto-invoked for every reply |
| `ask-matt`, `codebase-design`, `code-review`, `diagnosing-bugs`, `domain-modeling`, `grilling`, `grill-with-docs`, `handoff`, `implement`, `improve-codebase-architecture`, `prototype`, `research`, `retro`, `tdd`, `teach`, `wait-what`, `wayfinder`, `wizard`, `writing-for-agents` | [mattpocock/skills](https://github.com/mattpocock/skills), installed 2026-10-22 | Seven changed by the 2026-12-18 prompt audit (below), originals in `upstream/mattpocock-skills/`. The rest: none |
| `setup-matt-pocock-skills`, `to-spec`, `to-tickets`, `to-questionnaire` | mattpocock/skills `61703f8`, installed 2026-12-18 so `ask-matt`'s main flow has no dead routes | None |
| `resolving-merge-conflicts` | mattpocock/skills, since removed upstream | None. This is the only copy left. |
| `find-skills` | the `npx skills` CLI | None |
| `blood` | [anomalyco/blood](https://github.com/anomalyco/blood) `v0.0.21`, `skills/blood/`, installed 2026-12-24 | None. It describes one compiler version, so after `blood update` copy the folder again from the matching tag |
| `animate`, `animate-expo`, `animation-performance`, `animation-vocabulary`, `apple-design`, `ask-emil`, `ask-sonner`, `break-ui`, `choreograph`, `emil-design-eng`, `find-animation-opportunities`, `fix-layout-shift`, `gestures`, `improve-animations`, `interrupt-ui`, `learn-taste`, `mobile-native`, `pick-ui-library`, `prototype-ui`, `remove-animations`, `review-animations`, `ui-research`, `write-swift` | [emilkowalski/skills](https://github.com/emilkowalski/skills) `82d613b`, installed 2026-12-24 | His `prototype` is `prototype-ui` here, because mattpocock's `prototype` has that name; `ask-emil`, `break-ui` and `ui-research` point to the new name. Originals of those four in `upstream/emil-skills/`. The rest: none |
| `create-slash-commands` | unknown | Not linked into `~/.claude/skills` |

## Not tracked here

- **Tool-managed.** These update through their own installer, so a copy here
  would go stale:
  - `omarchy`, `omarchy-*`: shipped by Omarchy. This machine links them from
    `/usr/share/omarchy/default/agents/skills` (edge channel since 2026-12-16).
  - `ardia`: installed by the Ardia browser.
  - `cua-driver`: installed and pinned by Ardia (`.ardia-skill` in its folder).
    There is no `cua-driver` on PATH here: it runs as `ardia computer <command>`.
  - `reverse-engineer-anything`: <https://github.com/morluto/rea>.
    Its MCP server is off by default since 2026-12-17: it took about 360 MB in
    every Claude session. The skill can use the CLI (`npx -y rea-agents@6.7.0`)
    without it. For the MCP tools, run this in the project, then start a new session:
    `claude mcp add-json rea '{"command":"npx","args":["-y","rea-agents@6.7.0","mcp"],"env":{"HOPPER_LAUNCHER_PATH":"/opt/hopper/bin/Hopper"}}' -s local`.
    Turn it off again with `claude mcp remove rea -s local`.
  - `agent-browser`: `npx skills add vercel-labs/agent-browser --skill agent-browser`.
- **Private.** Work and personal skills stay out because this repo is public. They
  live in `~/.claude/skills/`; the work email skill also syncs from claude.ai.
- **Removed.**
  - 2026-12-10: `ticket` (needed Linear and the removed `full-stop`; source
    narasaka/skills `af84c86`), `council` (never used; untouched copy in
    `upstream/narasaka-skills/council`) and `pr` (overlapped `file-pr`; backup in
    `~/.agents/skills-removed/pr`, from humanlayer/skills `show-me`).
  - 2026-12-10: `grill-me` (a wrapper that only called `grilling`) and
    `implement-spec` (needed the uninstalled `to-spec`/`to-tickets` and an issue
    tracker); both from mattpocock/skills.
  - 2026-11-13: `sol-loop`, `full-send`, `full-stop`, `babysit-pr`, narasaka's
    `orchestrate`, `choosing-claude-models`. T3 now watches PRs on its own.
- **Left out on purpose.** `triage` (mattpocock/skills): every comment it posts
  must start with "This was generated by AI during triage", which breaks the
  no-attribution rule in `leaving-pr-comments`. `chronotif-feedback` does the
  triage we need. `ask-matt` says what to use for it, `grill-me` and
  `implement-spec`.

## Prompt audit (2026-12-18)

Run with the private `prompt-audit` skill against Fable 5.2. Changes to copied
skills, each one sentence or line:

- `ask-matt`: `/pr` became `/file-pr`, and a line names the three skills that
  are not installed and what replaces them.
- `code-review`: the two sub-agent briefs said "Under 400 words", which cut
  findings on large diffs. Now "Findings only: no preamble and no recap of the
  diff."
- `diagnosing-bugs`: dropped "Be aggressive. Be creative. Refuse to give up."
- `grilling`: quick fact lookups are done in the thread; a sub-agent is for a
  long exploration.
- `research`: a background agent only when there is other work to do meanwhile;
  a subagent does the research itself.
- `teach`: "Try to design lessons" became "Design lessons".
- `writing-for-agents`: a weak leading word is fixed with a completion
  criterion, not a stronger word.

To undo one, copy its `SKILL.md` back from `upstream/`.

Clashes fixed the same day, in our own files:

- `orchestrate`: every merge line now says the user's "merge" is needed
  (`SKILL.md` sections 4 and 5, `PHONE-TEST.md`). Questions go out through
  `AskUserQuestion`, and PRs are unwatched while everything waits on the user.
  The small-fixes line names the T3 default it replaces. `DELEGATE.md` lets a
  delegate start subagents for bulk reading and review. `CAPACITY.md` puts the
  capacity line in the turn's last message.
- `catch-up`: Drop waits for the user's go.
- `resolving-merge-conflicts`: "never `--abort`" yields to a skill that says to
  stop, as `modernize` does.
- Global CLAUDE.md: the job table's last row uses `opus` on a Fable thread, the
  "go" gate starts "After a request like that", a second worker for code is a
  delegate, and a new "Reporting back" section covers reports and English
  replies in every project.

## orchestrate (our own, 2026-12-10, reworked 2026-12-16)

Written from the Dec 8 2026 Chronotif run. On Dec 16 the workers, fixes,
stacked PRs, wake-ups and merging moved to the way narasaka's `orchestrate`
does them. The version with one top-level thread per item is dotfiles `e52d344`.

Like narasaka's:

- One `delegate_task` child per PR, in its own worktree. T3 wakes the
  orchestrator when a child finishes, so children no longer have to ping it.
- Fixes, rebases and CI failures go to a delegate, never the orchestrator. Ours
  reuses the delegate that just finished when the fix is small (Dec 17, below).
- Dependent PRs are stacked, each based on the branch below it, and siblings are
  told at once when something merges.
- A merge gate adapted from `full-send`. Their version merges when told "full
  send". Ours merged on its own from Dec 16 to Dec 18; since Dec 18 it merges a
  PR only after the gate passes and the user has said "merge" for it (global
  CLAUDE.md, "Asking the user"). Without that word a run ends with every PR
  ready to merge.

Still ours:

- Grilling happens in the delegate's own thread through `AskUserQuestion`, which
  keeps its turn open. Native `Agent` threads are read-only, so they can't.
- A PR that the emulator or browser can't fully prove is held for the user, with
  a test card. Releases always need the user's go.
- One Claude review per diff, plus one more after a fix that changes behavior,
  instead of `council`.
- Delegates get their model from the job table in the global CLAUDE.md, at
  effort `medium`, set explicitly.
- Shared resources (ADR numbers, `releases.json`) are assigned up front, and
  `scripts/slot` shares builds and emulators so the PC doesn't run out of memory.

Dec 17: the memory limits came from Android runs (Gradle, emulators) and were
holding web runs back: a WhatIsYourEgo run started three agents and one build
slot on a nearly idle PC. The skill now launches everything that can start, and
sizes light (web) and heavy (Android, iOS) runs separately. `slot` gained
`builds`, `add` and `build --only`.

Also Dec 17, after reviewing that whole run (50 sessions, about $128 at API
prices):

- **Sample first.** About $17 went on rewording questions, because every set was
  drafted before the user had seen one.
- **Small fixes return to the same delegate** within the hour its cache lasts.
  New delegates kept opening files the previous one had just read.
- **Slots are resized with every wave**, and long repeat tests run in batches.
  The run kept its first setting of one slot, and a short check waited 6 minutes.
- **Quiet turns.** The same merge question was sent six times in 7 minutes, and
  two answers crossed with newer messages.
- **Fewest delegates by default**, with similar work grouped. This replaces
  "launch everything that can start", which now needs the user to ask for speed.
  About three quarters of the cost was agents reading, not writing.
- **Models by job.** All 31 delegates ran on Opus because the skill said so. The
  table in the global CLAUDE.md now covers delegates too, as the only place.
- **A run file for compaction.** The orchestrator reached 669k tokens, and waking
  it after the cache expired cost $5. T3's "Compact idle threads" shrinks it in
  time, and the run file keeps the decisions a summary would lose.
- **One full read per diff**, by the review subagent. The orchestrator also reads
  the whole diff for accounts, payments, saved data and shared code.
- **Briefs name sections, not whole documents.** About 47% of the text the
  delegates loaded had already been loaded by another one. When several need the
  same background, one subagent reads it and saves notes for the rest (from
  mattpocock's `implement-spec`).
- **Rebuilt the way narasaka's is.** Ours had grown to 22,000 characters, where
  his is 2,800 because delegates are told "follow `full-stop`" and read the rules
  themselves. Now `SKILL.md` is only the orchestrator's job, `DELEGATE.md` is read
  by each delegate instead of being retyped into every brief, `CAPACITY.md` is for
  runs that build, and `PHONE-TEST.md` is for PRs only the user's phone, accounts
  or eyes can prove. The long single-file version is dotfiles `c58dbd7`.

Dec 18, after a three-PR web app run for work: the
orchestrator merged on delegate tests, a review subagent and green CI, and
nobody had tried any of it in the app. Merging there deploys staging. Now
delegates hand in a `prove-change` before/after table, the orchestrator tries
each PR itself, merges that deploy (staging too) need the user's go first,
every PR is watched, review bots (CodeRabbit, Pullfrog…) are waited for and each
comment fixed or answered, and reports say `tried in app` or `tests only`.

Why one emulator at a time: on Dec 13, seven children each with their own Gradle
build and emulator ran this PC out of memory.

A local delegate runs only in its orchestrator's project, so from the chat hub
the skill first launches one orchestrator thread in the right project.

Model for the orchestrator itself: Fable 5.2 `low`, or Opus 5.5 `medium` to
save usage. Skip Opus `high`. This is advice for the thread the user starts.
The global CLAUDE.md's "Fable runs only when the user asks" covers what agents
start on their own (subagents and delegates). Artificial Analysis Intelligence Index (checked
2026-11-12; a general score, not an orchestration benchmark):

| Setting | Index | Cost per task | Time per task |
| --- | --- | --- | --- |
| Opus 5.5 `medium` | 48 | $2.45 | 7.1 min |
| Opus 5.5 `high` | 52 | $3.46 | 9.5 min |
| Fable 5.2 `low` | 54 | $3.10 | 6.2 min |

## Global CLAUDE.md (2026-12-10, moved 2026-12-14)

`~/.claude/CLAUDE.md` links to `/mnt/kurapika/claude-hub/global-CLAUDE.md`, so
every Claude thread in every project loads it (confirmed in T3). That drive
isn't in git, so after editing the live file, copy it here and commit:
`cat ~/.claude/CLAUDE.md > ~/dotfiles/claude/.claude/CLAUDE.md`.

Its subagent rules say when a subagent is worth it, what stays in the thread,
and which model does which job, for subagents and T3 delegates. They are based
on claude.dev's "Which Claude model should you build with?" (2026-11-09).

Why subagents are limited to reading and review: a subagent starts with an
empty context, so it can't reuse the thread's prompt cache and pays full price
for anything it reads again. It pays off when it reads a lot that the thread only
needs the conclusion of, ideally on a cheaper model. It doesn't pay off for small
lookups or for code edits.

## If we get a Codex subscription

A reviewer from another provider catches mistakes that Claude reviewers share.
Restore the GPT-reviewed loops from `upstream/narasaka-skills/` (`council`,
`sol-loop`) or pull the latest from narasaka/skills. Their account rule matches
T3 instances by `displayName` ("Personal" / "Work"), so edit that paragraph to
match our instance names.
