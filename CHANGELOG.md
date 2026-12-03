# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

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

[Unreleased]: https://github.com/sdd410/claude-agy-cowork/compare/v1.2.1...HEAD
[1.2.1]: https://github.com/sdd410/claude-agy-cowork/compare/v1.2.0...v1.2.1
[1.2.0]: https://github.com/sdd410/claude-agy-cowork/compare/v1.1.0...v1.2.0
[1.1.0]: https://github.com/sdd410/claude-agy-cowork/compare/v1.0.0...v1.1.0
[1.0.0]: https://github.com/sdd410/claude-agy-cowork/releases/tag/v1.0.0
