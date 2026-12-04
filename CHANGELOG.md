# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.3.0] - 2026-12-04

### Added
- Live step rendering (`scripts/agy-render.jq`) for `agy --output-format stream-json`, printing timestamped tool calls, command exit codes and output tails, agent responses, and final token/duration summaries while saving raw events to `<stamp>-<brief>.ndjson`.
- `scripts/agy-watch` (`agy-watch [--once] [logfile]`) to follow `~/.claude/agy-logs/latest.log` across runs with optional TTY colours, or follow a single run with `--once` (exiting on `=== agy finished` or if the header PID dies).
- Colour-coded `agy-watch` output (orange for Claude's prompt, blue for `agy` steps, red for `✗` errors and their output, dim grey for delegate plumbing) controlled by `AGY_WATCH_COLOR=auto|always|never` and `NO_COLOR`.
- Automatic Terminal watch window launch on macOS when `agy-delegate` starts (controlled by `AGY_WATCH_WINDOW`, forced off when `CI` is set).
- `latest.log` symlink in `~/.claude/agy-logs/` pointing to the newest run log, full prompt header, and `=== agy finished ===` footer on all exit paths.
- Live-view documentation in `SKILL.md` (including Claude Monitor tool workflow) and `README.md`, plus tests for stream-json rendering, `jq` fallback, `latest.log`, footers, and `agy-watch`.

### Changed
- `agy-delegate` prints `agy log: <path>` to stdout as well as stderr, passes `--output-format stream-json` when `jq` and `agy-render.jq` are available, and falls back to plain text mode with a note when `jq` is missing.

## [1.2.1] - 2026-12-03

### Fixed
- `agy-delegate` now enters the workdir by its resolved (physical) path, so agy no longer has every file write auto-denied when the workdir path contains a symlink (for example `/tmp/...` on macOS).

## [1.2.0] - 2026-12-03

### Added
- One-command installer `install.sh` (`curl -fsSL https://raw.githubusercontent.com/sdd410/claude-agy-cowork/develop/install.sh | bash`) with `--on` and `--no-superpowers` options; also installs/updates `superpowers` and warns when `agy` is missing.
- GitHub Actions CI workflow (`.github/workflows/ci.yml`) running `shellcheck -S warning`, `bash tests/run.sh` on `ubuntu-latest` and `macos-latest`, and Claude Code plugin manifest validation on every PR.
- Recorded terminal demo (`assets/demo.gif`, `demo/`) and social preview image (`assets/social-preview.png`, `assets/social-preview.html`).
- `CONTRIBUTING.md`, GitHub issue forms (`.github/ISSUE_TEMPLATE/`), PR template (`.github/pull_request_template.md`), and this `CHANGELOG.md`.
- README badges, `Demo`, `Contributing`, and `License` sections.

### Changed
- `tests/run.sh` ignores binary files in the repository email check (`grep -rnIE`), replaces `printf | grep` with here-strings in `agy-delegate` assertions, and adds `install.sh` permission/syntax checks and stubbed integration tests.
- `plugins/agy-workflow/skills/agy-workflow/scripts/agy-delegate` adds `# shellcheck disable=SC2046` annotations for intentional PID-list word splitting. No change to the plugin's runtime behaviour.

## [1.1.0] - 2026-11-30

### Added
- `agy-delegate` stall watchdog (`AGY_WATCH_INTERVAL`, default `300`s, `0` disables) printing `agy-delegate: STALL?` with descendant processes.
- `AGY_STALL_KILL=K` option to auto-kill `agy` and its descendants after `K` consecutive quiet intervals, exiting with code `124`.
- Leftover process detection and cleanup when `agy` exits while child processes are still running, naming them in the log.
- `SKILL.md` hard rules for briefs (no servers or watchers) and a "When agy stalls" section.
- Tests in `tests/run.sh` covering stall detection, file-activity reset, auto-kill, and leftover child cleanup.

## [1.0.0] - 2026-11-29

### Added
- First release: `agy-workflow` plugin with `/agy-workflow on|off|status` (flag file `~/.claude/agy-workflow.on`).
- `SessionStart` hook (`hooks/session-start.sh`) that injects the workflow reminder only when ON.
- `agy-delegate` script running a brief with `agy`, saving logs to `~/.claude/agy-logs/`, and preserving `agy`'s exit code.
- Single-repo marketplace layout (`.claude-plugin/marketplace.json` -> `plugins/agy-workflow/`).
- Test suite (`tests/run.sh`).

[Unreleased]: https://github.com/sdd410/claude-agy-cowork/compare/v1.3.0...HEAD
[1.3.0]: https://github.com/sdd410/claude-agy-cowork/compare/v1.2.1...v1.3.0
[1.2.1]: https://github.com/sdd410/claude-agy-cowork/compare/v1.2.0...v1.2.1
[1.2.0]: https://github.com/sdd410/claude-agy-cowork/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/sdd410/claude-agy-cowork/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/sdd410/claude-agy-cowork/releases/tag/v1.0.0
