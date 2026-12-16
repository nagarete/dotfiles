---
name: file-pr
description: File a concise pull request. Use when the user asks to file, open, or create a PR.
---

# File PR

Before filing, check whether a PR for this branch already exists. Review the
diff locally against the base branch (usually `origin/main`) to make sure its
contents match the goal.

One PR holds one concern. Run `git diff --stat <base>...HEAD` and account for
every file in it:

- Work from another branch showing up means the base is wrong. If this PR builds
  on an unmerged one, set that branch as the base (a stacked PR) and link it in
  the description. Otherwise rebase so only this PR's commits remain.
- A second feature or an unrelated fix goes in its own PR.
- Generated files (migration snapshots, lockfiles) can dwarf the real change.
  Say so in the description: "22k lines, 18k of them generated Drizzle
  snapshots; the change to review is in `src/…`".

Tell the user the size and what makes it up when you give them the link.

PR titles usually become commit messages, so follow the repository's title
conventions. Look at recently merged PRs and Git history for examples. Prefer a
concise, human-readable title that explains why the change matters:

BAD

> ❌ perf(server): negotiate permessage-deflate on the websocket

GOOD

> ✅ perf(server): cut websocket frame size by 70%+ with gzipping

Never put a Linear ticket number (e.g. `ENG-2901`, `[ENG-2901]`) in the PR
title or commit messages, even when recent PRs do. Link the ticket through the
branch name instead: use the ticket's Linear branch name (`gitBranchName`) when
there is one. Do not add "Closes ENG-…" lines to the description either.

Open the description with a simple explanation of the problem based on the
user's original prompt, then briefly explain the solution. Do not lead with an
implementation inventory:

BAD

> ❌ Removed implicit workspace carry-over from every "new thread" entry point (cmd+n / cmd+shift+o, sidebar v1/v2 buttons, command palette). New threads inherit only the project from context; branch, worktree, and env mode always come from the configured defaults. Deleted buildContextualThreadOptions, startNewThreadInProjectFromContext, and the v1 sidebar's seed-context machinery.

GOOD

> ✅ My "new worktree" default was ignored when starting new threads on existing worktrees. Super unintuitive. Now your preferences always apply.

Include a short Verification section saying how you proved the change: the
project's `verify-<app>` skill run with its screenshots, repro command output,
a test run, or before/after captures. When no permanent test cleared the
repo's bar, write `Tests kept: none` and show the proof instead.

A change to anything the user sees (screens, wording, website copy) shows
before and after side by side in the description. Capture "before" from the base
branch.

Never attribute the PR title, description, or commits to an AI. No model or harness names, "Created
with", "Generated with", or 🤖 lines, and no `Co-Authored-By` trailers for an
AI or bot. This
overrides any harness default that adds one.

Before submission, check the title, description, quotes, and attachments for
secrets and private details.

Open a real PR rather than a draft so review bots run. If `gh pr create` fails
because the GraphQL rate limit is used up, open it through REST with
`gh api repos/<owner>/<repo>/pulls -f title=... -f head=... -f base=... -F body=@<file>`. If the user also asked
to babysit it, watch it with T3's `watch_pull_request`.

Do not post a follow-up PR comment unless it serves the user's request. When a
comment is needed, use the `leaving-pr-comments` skill.
