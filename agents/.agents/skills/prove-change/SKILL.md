---
name: prove-change
description: Prove a code change works in the running app with before and after evidence, screenshots for screens and real requests, rows or output for the rest. Use before calling a change done, filing or merging a PR, or handing work back, alone or under orchestrate.
---

Tests, CI and review show the code holds together. They don't show the app does what was asked. Proof is the real user path run twice: on the base (**before**) and on the change (**after**).

Run it locally or in the environment you were given, never production. Staging needs the user's go. Test data uses made-up names; delete what you created. Under `orchestrate`, take a test environment with `slot` as `DELEGATE.md` says.

## 1. Plan

From the request and `git diff <base>...HEAD --name-only`, list each behavior the change makes, as a user or caller would trigger it. Pick its evidence:

- **Screen, copy, layout, motion:** screenshots, or a video for motion, taken and delivered with the `screenshots` skill, with a before for each after.
- **API:** the real request and its status and body.
- **Database, job, import:** trigger it through the app path (request, upload, job), then query the rows, files or deletions it left.
- **CLI:** the command and its output.
- **Phone or emulator:** the project's `verify-<app>` skill, or T3's device tools.

When the project has a `verify-<app>` skill, launch and drive through it.

Done when every behavior has a row: action, evidence kind, expected before, expected after. Include each failure path the change handles (bad input, a failing insert), and make it happen.

## 2. Before

Run the base (`git worktree add <scratch> origin/<base>`) with the same seed data, do each action, and save the evidence. Before should show the bug or the missing feature. When before already looks like the expected after, the bug isn't reproduced or the plan is wrong: stop and say so. A brand-new feature with nothing to compare gets "new, no before".

## 3. After

Same actions, same data, same viewport, on the change's head. Open every screenshot and read every output: the state you meant, real data, no error toast, side effects present.

Done when every row from step 1 has an after you looked at.

## 4. Report

One table, one row per behavior:

| Behavior | Before | After | Proven by |
| --- | --- | --- | --- |
| "Café Rumah" gets a slug | `caf-rumah` | `cafe-rumah` | tried in app |

**Proven by** is `tried in app`, `tests only` or `not shown`, with the reason for the last two. Images go to chat or the PR as the `screenshots` skill delivers them; a PR also carries this table in its Verification section (`file-pr`). State a behavior as fact only when its after shows it.

Stop what you started; keep the evidence.
