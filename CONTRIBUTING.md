# Contributing to `claude-agy-cowork`

Thank you for helping improve `claude-agy-cowork` (`agy-workflow`)!

## Ways to help

- **Bug reports:** Open a [bug report](https://github.com/sdd410/claude-agy-cowork/issues/new?template=bug_report.yml).
- **Questions and ideas:** Start a thread in [GitHub Discussions](https://github.com/sdd410/claude-agy-cowork/discussions) or submit a [feature request](https://github.com/sdd410/claude-agy-cowork/issues/new?template=feature_request.yml).
- **Pull requests:** Fixes, tests, and docs improvements targeting `develop` are welcome.

## Development setup

Clone the repository:

```bash
git clone https://github.com/sdd410/claude-agy-cowork.git
cd claude-agy-cowork
```

Prerequisites for running checks locally:
- `bash` (scripts must stay compatible with macOS default bash 3.2)
- `python3` (used for JSON validation and test assertions; no external packages required)
- `shellcheck`
- `git`

Optional for end-to-end manual testing:
- Antigravity (`agy` CLI) installed and signed in
- Claude Code (`claude` CLI) installed

## Run the checks

Run the full test suite (no external dependencies):

```bash
bash tests/run.sh
```

Run `shellcheck` with the same severity and script list as [`.github/workflows/ci.yml`](.github/workflows/ci.yml):

```bash
shellcheck -S warning \
  install.sh \
  demo/setup.sh \
  plugins/agy-workflow/hooks/session-start.sh \
  plugins/agy-workflow/skills/agy-workflow/scripts/agy-mode \
  plugins/agy-workflow/skills/agy-workflow/scripts/agy-delegate \
  tests/run.sh
```

Validate the marketplace and plugin manifests (needs the Claude Code CLI; an `ICON_MISSING` warning is expected):

```bash
claude plugin validate .
claude plugin validate plugins/agy-workflow
```

CI runs `shellcheck` on `ubuntu-latest`, the test suite on both `ubuntu-latest` and `macos-latest`, and `claude plugin validate` on every pull request.

## Try your change in Claude Code

From a local clone, add the repo as a local marketplace (or load the plugin directory directly), then restart Claude Code:

```bash
claude plugin marketplace add ./
# or load without installing into the marketplace:
claude --plugin-dir plugins/agy-workflow
```

## Project layout

```text
.
├── .claude-plugin/marketplace.json                        # Marketplace manifest ("agy-cowork")
├── .github/                                               # CI workflow, issue forms, and PR template
├── assets/                                                # Demo GIF and social preview assets
├── demo/                                                  # VHS tape and setup script for the demo
├── install.sh                                             # One-command installer (--on, --no-superpowers)
├── plugins/agy-workflow/
│   ├── .claude-plugin/plugin.json                         # Plugin manifest ("agy-workflow")
│   ├── hooks/
│   │   ├── hooks.json                                     # SessionStart hook registration
│   │   └── session-start.sh                               # Injects workflow reminder when ON
│   └── skills/agy-workflow/
│       ├── SKILL.md                                       # Workflow instructions and brief rules
│       └── scripts/
│           ├── agy-mode                                   # Toggle ON/OFF/status (~/.claude/agy-workflow.on)
│           └── agy-delegate                               # Runs agy with watchdog, logging, and cleanup
├── tests/run.sh                                           # Portable bash + python3 test suite
├── CHANGELOG.md                                           # Version history (Keep a Changelog)
└── README.md                                              # Project overview and usage docs
```

## Guidelines

- **Bash 3.2 compatibility:** Target macOS default bash 3.2 (avoid bash 4+ features like associative arrays, `mapfile`/`readarray`, or `${var,,}`).
- **macOS + Linux portability:** Keep all scripts portable across BSD/macOS and GNU/Linux userlands (for example `stat`, `ps`, `grep`, `find`).
- **Tests for behaviour changes:** Add or update a test in `tests/run.sh` for every behaviour change.
- **No personal paths:** Never hardcode personal paths such as `~/.claude/bin`; use `${CLAUDE_SKILL_DIR}` and `${CLAUDE_PLUGIN_ROOT}` inside the plugin.
- **No email addresses:** Do not put email addresses in any repository file (enforced by `tests/run.sh`).
- **Keep docs current:** Update `README.md` when user-facing behaviour changes and add an entry under `## [Unreleased]` in `CHANGELOG.md`.

## Pull requests

- Branch from `develop` and open your PR into `develop`.
- Keep PRs small and focused on one change.
- Fill out [`.github/pull_request_template.md`](.github/pull_request_template.md).
- Ensure CI (`shellcheck`, `tests/run.sh` on Ubuntu and macOS, and plugin manifest validation) is green.

## Releasing (maintainers)

1. Bump the version in **both**:
   - `.claude-plugin/marketplace.json` (`metadata.version` and `plugins[0].version`)
   - `plugins/agy-workflow/.claude-plugin/plugin.json` (`version`)
2. In `CHANGELOG.md`, move the `## [Unreleased]` items into a new `## [X.Y.Z] - YYYY-MM-DD` section and update the comparison links at the bottom.
3. Commit the release prep, tag `vX.Y.Z`, push, and create the GitHub release:
   ```bash
   git tag vX.Y.Z
   git push origin develop vX.Y.Z
   gh release create vX.Y.Z --notes-file <section-file>
   ```

## License

By contributing, you agree that your contributions will be licensed under the [MIT License](LICENSE).
