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
2. Run it from the project root with `run_in_background: true`:
   `"${CLAUDE_SKILL_DIR}/scripts/agy-delegate" "$PWD" <brief.md> [effort]` (effort defaults to `high`).
   Read the `agy log: <path>` line from its output, then start the Monitor tool with command
   `"${CLAUDE_SKILL_DIR}/scripts/agy-watch" --once <path>`, `timeout_ms` `1800000`, and description
   `agy: <task name>`. If the Monitor expires while `agy-delegate` is still running, re-arm it on the
   same log path. Keep relaying progress to the user in one short line per notable step (no need to
   repeat every line). Still wait for the background completion notification before reviewing.
   The rendered log and raw `.ndjson` are saved in `~/.claude/agy-logs/`.
3. Review it. Do not trust `agy`'s `REPORT:` on its own: check `git diff` (or the changed files), run
   the tests and the build yourself, and check the work against the plan and the spec.
4. If there are problems, write `task-N-fix-M.md` with the specific findings (file:line, expected
   vs actual) and delegate again. After 3 failed rounds on one task, stop and tell the user.
5. Mark the task done only after your own verification passes, then move on to the next task.

Independent tasks may run as parallel `agy` delegations only if they touch disjoint files.

## Watching agy live

- **Rendered log & raw events:** Each run writes a human-readable log (`~/.claude/agy-logs/<stamp>-<brief>.log`) showing the full prompt sent to `agy` followed by timestamped steps, plus the raw event stream in `<stamp>-<brief>.ndjson`. `~/.claude/agy-logs/latest.log` is always symlinked to the newest run.
- **Follow in a terminal:** Run `"${CLAUDE_SKILL_DIR}/scripts/agy-watch"` to tail `latest.log` across runs (or `--once <logfile>` to follow one run and exit when it finishes).
- **Colour-coded output:** `agy-watch` colours Claude's prompt orange, `agy`'s steps blue, errors red, and delegate plumbing dim grey on a TTY (`AGY_WATCH_COLOR=auto|always|never`, honours `NO_COLOR`).
- **Auto-opened watch window (macOS):** When `agy-delegate` starts on macOS (`osascript` present and no non-`--once` `agy-watch` already running), it opens a Terminal window running `agy-watch`. Set `AGY_WATCH_WINDOW=0` to turn this off (it is also forced off when `CI` is set).
- **Requires `jq`:** Live step rendering uses `jq` (`--output-format stream-json` + `agy-render.jq`). If `jq` is missing, `agy-delegate` falls back to plain text mode and notes it in stderr and the log.
- **Monitoring from Claude:** Always run `agy-delegate` with `run_in_background: true`, read `agy log: <path>` from its output, and attach Monitor with `"${CLAUDE_SKILL_DIR}/scripts/agy-watch" --once <path>` (`timeout_ms: 1800000`, description `agy: <task name>`), re-arming if it expires before `agy-delegate` finishes. Relay one short line per notable step, and still wait for the background completion notification before reviewing.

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
