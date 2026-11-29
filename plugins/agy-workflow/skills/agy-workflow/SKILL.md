---
name: agy-workflow
description: Switchable workflow where Claude thinks, designs, plans, creates tasks and reviews (superpowers skills) while Antigravity (agy) does the implementation. Use when the session says AGY-WORKFLOW IS ON, or when the user types /agy-workflow [on|off|status].
---

# Claude plans and reviews, Antigravity builds

## Requirements

- **`superpowers` plugin** must be installed (this workflow uses its `brainstorming`, `writing-plans`, `requesting-code-review`, `verification-before-completion`, and `finishing-a-development-branch` skills).
  - If `superpowers` skills are not available, tell the user how to install the plugin:
    1. `/plugin marketplace add obra/superpowers-marketplace`
    2. `/plugin install superpowers@superpowers-marketplace`
    and otherwise follow the same phases manually.
- **`agy` CLI** (Antigravity) must be installed, on your `PATH`, and signed in.

## The switch

- `/agy-workflow on` → run `"${CLAUDE_SKILL_DIR}/scripts/agy-mode" on`
- `/agy-workflow off` → run `"${CLAUDE_SKILL_DIR}/scripts/agy-mode" off`
- `/agy-workflow status` (or no argument) → run `"${CLAUDE_SKILL_DIR}/scripts/agy-mode" status`

The flag file is `~/.claude/agy-workflow.on`. The plugin's SessionStart hook puts a reminder into
every new session while it is ON. A toggle takes effect in the current session right away, because
this skill says so. **When it is OFF, ignore everything below and work as normal.**

## Who does what (when ON)

| Phase | Who | How |
|---|---|---|
| Think / clarify / design | Claude | `superpowers:brainstorming` |
| Write the plan and split it into tasks | Claude | `superpowers:writing-plans` and a todo list per task |
| Implement each task | **Antigravity** | `"${CLAUDE_SKILL_DIR}/scripts/agy-delegate" <workdir> <brief.md>` |
| Review each task | Claude | read the diff, run the tests yourself, `superpowers:requesting-code-review` style checklist |
| Fixes | **Antigravity** | a new brief listing the exact review findings |
| Final verification | Claude | `superpowers:verification-before-completion`, then `superpowers:finishing-a-development-branch` |

Claude does **not** write implementation code while this is ON. Claude may edit specs, plans and
briefs only. Use `"${CLAUDE_SKILL_DIR}/scripts/agy-delegate"` in place of
`subagent-driven-development` and `executing-plans`.

## Delegating a task

1. Write a self-contained brief to `<scratchpad>/agy-briefs/task-N-<slug>.md`. `agy` has none of
   this conversation's context, so include:
   - the goal and how it fits the plan (link or paste the relevant plan section)
   - the exact files to create or change, and conventions to follow
   - the tests to write first (TDD) and the commands that must pass
   - what is out of scope: no unrelated refactors and no commits unless asked
   - a `HARD RULES` block in every brief: never run dev/preview servers or watchers, never wait on
     a background command, every command must finish by itself; Claude runs long builds/renders
     itself after review
2. Run it from the project root:
   `"${CLAUDE_SKILL_DIR}/scripts/agy-delegate" "$PWD" <brief.md> [effort]` (effort defaults to `high`).
   For long tasks use `run_in_background: true` and wait for the notification. Do not poll.
   The full log is saved in `~/.claude/agy-logs/`.
3. Review it. Do not trust `agy`'s `REPORT:` on its own: check `git diff` (or the changed files), run
   the tests and the build yourself, and check the work against the plan and the spec.
4. If there are problems, write `task-N-fix-M.md` with the specific findings (file:line, expected
   vs actual) and delegate again. After 3 failed rounds on one task, stop and tell the user.
5. Mark the task done only after your own verification passes, then move on to the next task.

Independent tasks may run as parallel `agy` delegations only if they touch disjoint files.

## When agy stalls

`agy-delegate` runs a watchdog that prints `agy-delegate: STALL?` lines when neither the log nor
files in the workdir change for an interval (every 5 min by default; tune with `AGY_WATCH_INTERVAL`,
or auto-kill after N quiet intervals with `AGY_STALL_KILL`). If `agy` exits or is auto-killed with
child processes still running, `agy-delegate` stops them and names them in the log. When you see a `STALL?` line (or a
background `agy-delegate` run has been silent for a long time):

1. Read the tail of the log in `~/.claude/agy-logs/` and inspect the listed child processes (for
   example a dev server, preview server, or watcher).
2. Stop the run if it is stuck, check what changes are already on disk, and re-brief `agy` with the
   cause and reminder not to start long-lived processes.
3. Also note: `agy` sometimes exits without printing the `REPORT:` section — always verify the
   actual files and tests on disk.

## When agy is unavailable

If `agy` is missing, not signed in, or keeps erroring on things outside the code (quota, auth),
tell the user and ask whether to implement it yourself this time. Do not switch over silently.
