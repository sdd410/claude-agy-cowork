# claude-agy-cowork (`agy-workflow`)

[![CI](https://github.com/sdd410/claude-agy-cowork/actions/workflows/ci.yml/badge.svg?branch=develop)](https://github.com/sdd410/claude-agy-cowork/actions/workflows/ci.yml) [![Release](https://img.shields.io/github/v/release/sdd410/claude-agy-cowork)](https://github.com/sdd410/claude-agy-cowork/releases/latest) [![License](https://img.shields.io/github/license/sdd410/claude-agy-cowork)](LICENSE)

**Let Claude Code think, plan, and review — and let Antigravity (`agy`) write the code.** `agy-workflow` is a switchable Claude Code plugin that pairs Claude's planning and code-review skills with the `agy` CLI so you get structured design upfront, automated implementation per task, and strict verification before anything is marked done. Turn it ON when you want that split workflow, and turn it OFF anytime to use Claude Code normally.

| Phase | Who | How |
|---|---|---|
| Think / clarify / design | **Claude** | `superpowers:brainstorming` |
| Write the plan and split into tasks | **Claude** | `superpowers:writing-plans` + task list |
| Implement each task | **Antigravity (`agy`)** | Self-contained brief run via `agy-delegate` |
| Review each task | **Claude** | Reads `git diff`, runs tests, checks against the plan (`superpowers:requesting-code-review`) |
| Fixes (if needed) | **Antigravity (`agy`)** | New brief with exact review findings (up to 3 rounds) |
| Final verification | **Claude** | `superpowers:verification-before-completion` and `superpowers:finishing-a-development-branch` |

---

## Demo

![agy-workflow demo: turning the workflow on, the SessionStart reminder, and agy building a task from a brief](assets/demo.gif)

A real run, recorded with [vhs](https://github.com/charmbracelet/vhs) from [`demo/demo.tape`](demo/demo.tape).

---

## Prerequisites

1. **Claude Code** installed and working.
2. **Antigravity (`agy` CLI)** installed, available on your `PATH`, and signed in. Verify in your terminal with:
   ```bash
   agy --version
   ```
3. **`superpowers` plugin** installed inside Claude Code (used for brainstorming, planning, code review, and verification):
   ```text
   /plugin marketplace add obra/superpowers-marketplace
   /plugin install superpowers@superpowers-marketplace
   ```

---

## Install

### One command

```bash
curl -fsSL https://raw.githubusercontent.com/sdd410/claude-agy-cowork/develop/install.sh | bash
```

This adds the `agy-cowork` marketplace, installs `agy-workflow` and its `superpowers` dependency, and warns if the `agy` CLI is missing.

Optional flags (pass after `bash -s --`):
- **Install and turn ON immediately:**
  ```bash
  curl -fsSL https://raw.githubusercontent.com/sdd410/claude-agy-cowork/develop/install.sh | bash -s -- --on
  ```
- **Skip `superpowers` installation:**
  ```bash
  curl -fsSL https://raw.githubusercontent.com/sdd410/claude-agy-cowork/develop/install.sh | bash -s -- --no-superpowers
  ```

Prefer to read it first? Inspect [install.sh](install.sh) or download and run it locally (`bash install.sh --help`).

### Manual install

#### Option A: Inside Claude Code
Run these two commands in a Claude Code session:
```text
/plugin marketplace add sdd410/claude-agy-cowork
/plugin install agy-workflow@agy-cowork
```

#### Option B: From your terminal
```bash
claude plugin marketplace add sdd410/claude-agy-cowork
claude plugin install agy-workflow@agy-cowork
```

**Restart Claude Code** after installing so the plugin's skill and `SessionStart` hook load cleanly.

---

## Usage

Toggle the workflow anytime inside Claude Code:
- `/agy-workflow on` — turn ON the Claude-plans / Antigravity-builds workflow
- `/agy-workflow status` — check whether it is currently ON or OFF
- `/agy-workflow off` — turn it OFF and go back to normal Claude Code behaviour

Once it is ON, just ask Claude to build something as usual. Instead of editing your source files directly, Claude writes a self-contained task brief (goal, exact files, tests to write first, out-of-scope rules) and hands it to `agy`, while full run logs are saved in `~/.claude/agy-logs/` so you can inspect every step.

### Watching agy live

When `jq` is installed, `agy-delegate` runs `agy` with `--output-format stream-json` and renders every step live with timestamps — showing the full prompt sent to `agy` at the top of the log, each tool call (`▶` / `✓` / `✗`), command exit codes and output tails, `agy`'s responses, and the final summary (`■`) — while saving the raw events alongside it in `.ndjson`.

- **Watch from any terminal:** Run `agy-watch` (inside the plugin's `scripts/` directory) to follow `~/.claude/agy-logs/latest.log` continuously across runs, or `agy-watch --once <logfile>` for a single run.
- **Colour-coded output:** `agy-watch` shows Claude's prompt in orange, `agy`'s steps in blue, errors in red, and delegate plumbing in dim grey on a TTY (`AGY_WATCH_COLOR=auto|always|never`, honours `NO_COLOR`).
- **Auto-opened Terminal window (macOS):** `agy-delegate` automatically opens a Terminal window running `agy-watch` on macOS if one isn't already open. Set `AGY_WATCH_WINDOW=0` to disable this.
- **No `jq` fallback:** If `jq` is not on your `PATH`, `agy-delegate` automatically falls back to plain text mode and logs a one-line note.

---

## How it works

- **Flag file (`~/.claude/agy-workflow.on`):** Switching ON creates this file; switching OFF removes it. Keeping the flag in `~/.claude/` means your ON/OFF state survives plugin updates.
- **SessionStart hook (`hooks/session-start.sh`):** Whenever a Claude Code session starts, clears, or compacts while the flag file exists, the hook injects an `AGY-WORKFLOW IS ON` reminder telling Claude to follow the `agy-workflow` skill and never write implementation code directly.
- **Delegate script (`scripts/agy-delegate`):** Runs `agy -p "<brief + report instruction>" --effort high --print-timeout 0` inside your project directory, streams output, saves a timestamped log to `~/.claude/agy-logs/`, and preserves `agy`'s exit code for Claude to inspect. While `agy` runs, a watchdog checks every `AGY_WATCH_INTERVAL` seconds (default `300`, or `0` to disable) for activity (log growth or any non-`.git`/non-`node_modules` regular file modified in the workdir); on a quiet interval it prints `agy-delegate: STALL? ...` (with descendant processes) once to stderr and the log, and if `AGY_STALL_KILL` (default `0`, never kill) is set to a positive integer `K`, it kills `agy` after `K` consecutive quiet intervals and exits with code `124`. If `agy` exits (or is auto-killed) with child processes still running, `agy-delegate` stops them and names them in the log.

---

## Update & Uninstall

Inside Claude Code:
- **Update:** `/plugin marketplace update agy-cowork`
- **Uninstall:** `/plugin uninstall agy-workflow@agy-cowork`

To fully reset, also remove the toggle file (and optionally your logs):
```bash
rm -f ~/.claude/agy-workflow.on
```

---

## Troubleshooting

- **`agy` not on `PATH`:** Install Antigravity, make sure the `agy` CLI binary is in a directory on your shell's `PATH` (for example `/usr/local/bin` or `~/.local/bin`), sign in, and confirm `agy --version` works in your terminal.
- **`superpowers` plugin missing:** Install it with `/plugin marketplace add obra/superpowers-marketplace` followed by `/plugin install superpowers@superpowers-marketplace`, or let Claude follow the same design/plan/review phases manually.
- **Hook not firing after install or update:** Fully restart Claude Code, then run `/hooks` inside Claude Code to verify the `SessionStart` hook is registered.
- **`agy` seems stuck:** Look for `agy-delegate: STALL?` lines in the log under `~/.claude/agy-logs/` (and the listed child processes). The most common cause is a dev/preview server or file watcher started by `agy` that never exits; stop the run, check what is already on disk, and re-brief `agy` not to start long-lived processes.

---

## Decisions

- **Dual marketplace + plugin repo layout:** `.claude-plugin/marketplace.json` at the repo root points to `./plugins/agy-workflow`, so users can add one GitHub repo and install `agy-workflow@agy-cowork` without a separate marketplace repo.
- **Flag and logs stored under `~/.claude/`:** Placing `agy-workflow.on` and `agy-logs/` in `$HOME/.claude/` keeps user toggle state and execution logs intact across plugin cache updates.
- **Skill-relative script paths (`${CLAUDE_SKILL_DIR}` and `${CLAUDE_PLUGIN_ROOT}`):** Replaced personal `~/.claude/bin/` and `~/.claude/hooks/` paths so the plugin works out-of-the-box from Claude Code's plugin cache.
- **Explicit argument validation in `agy-delegate`:** Checks argument count before directory/file checks so missing arguments consistently exit with code `2` instead of bash's parameter-expansion exit code `1`.
- **Clean `SessionStart` context injection:** When OFF, `session-start.sh` exits `0` with empty stdout so it adds zero context overhead to normal Claude Code sessions.

---

## Contributing

Contributions are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md) for setup, checks, and PR guidelines, and [CHANGELOG.md](CHANGELOG.md) for release history. For questions and ideas, use [GitHub Discussions](https://github.com/sdd410/claude-agy-cowork/discussions).

## License

Licensed under the [MIT License](LICENSE).
