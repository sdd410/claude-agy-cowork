#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat <<'EOF'
Usage: install.sh [OPTIONS]

Install the agy-workflow Claude Code plugin (and its superpowers dependency).

Options:
  --on               Turn agy-workflow ON after install ($HOME/.claude/agy-workflow.on)
  --no-superpowers   Skip installing the superpowers plugin
  -h, --help         Show this help message and exit

Environment:
  AGY_COWORK_REPO    GitHub repo for agy-cowork (default: sdd410/claude-agy-cowork)

When piping from curl, pass options after 'bash -s --':
  curl -fsSL https://raw.githubusercontent.com/sdd410/claude-agy-cowork/develop/install.sh | bash -s -- --on
EOF
}

install_superpowers() {
  local marketplaces_json="$1"
  local plugins_json="$2"
  local sp_ok=1

  if grep -q '"name": *"superpowers-marketplace"' <<< "$marketplaces_json"; then
    echo "==> Updating superpowers-marketplace..."
    if ! claude plugin marketplace update superpowers-marketplace </dev/null; then
      sp_ok=0
    fi
  else
    echo "==> Adding superpowers-marketplace (obra/superpowers-marketplace)..."
    if ! claude plugin marketplace add obra/superpowers-marketplace </dev/null; then
      sp_ok=0
    fi
  fi

  if [ "$sp_ok" -eq 1 ]; then
    if grep -q '"id": *"superpowers@superpowers-marketplace"' <<< "$plugins_json"; then
      echo "==> Updating superpowers@superpowers-marketplace..."
      if ! claude plugin update superpowers@superpowers-marketplace </dev/null; then
        sp_ok=0
      fi
    else
      echo "==> Installing superpowers@superpowers-marketplace..."
      if ! claude plugin install superpowers@superpowers-marketplace </dev/null; then
        sp_ok=0
      fi
    fi
  fi

  if [ "$sp_ok" -eq 0 ]; then
    echo "WARNING: failed to install superpowers plugin. You can install it manually:" >&2
    echo "  claude plugin marketplace add obra/superpowers-marketplace" >&2
    echo "  claude plugin install superpowers@superpowers-marketplace" >&2
  fi
}

main() {
  local turn_on=0
  local install_sp=1
  local repo="${AGY_COWORK_REPO:-sdd410/claude-agy-cowork}"
  local marketplaces_json=""
  local plugins_json=""

  while [ "$#" -gt 0 ]; do
    case "$1" in
      --on)
        turn_on=1
        shift
        ;;
      --no-superpowers)
        install_sp=0
        shift
        ;;
      -h|--help)
        usage
        exit 0
        ;;
      *)
        echo "Unknown option: $1" >&2
        usage >&2
        exit 2
        ;;
    esac
  done

  echo "==> Checking for Claude Code CLI..."
  if ! command -v claude >/dev/null 2>&1; then
    echo "Claude Code CLI not found. Install it first: https://claude.com/claude-code" >&2
    exit 1
  fi

  marketplaces_json="$(claude plugin marketplace list --json </dev/null 2>/dev/null || true)"
  plugins_json="$(claude plugin list --json </dev/null 2>/dev/null || true)"

  if grep -q '"name": *"agy-cowork"' <<< "$marketplaces_json"; then
    echo "==> Updating agy-cowork marketplace..."
    if ! claude plugin marketplace update agy-cowork </dev/null; then
      echo "Error: failed to update agy-cowork marketplace." >&2
      exit 1
    fi
  else
    echo "==> Adding agy-cowork marketplace ($repo)..."
    if ! claude plugin marketplace add "$repo" </dev/null; then
      echo "Error: failed to add agy-cowork marketplace ($repo)." >&2
      exit 1
    fi
  fi

  if grep -q '"id": *"agy-workflow@agy-cowork"' <<< "$plugins_json"; then
    echo "==> Updating agy-workflow@agy-cowork..."
    if ! claude plugin update agy-workflow@agy-cowork </dev/null; then
      echo "Error: failed to update agy-workflow@agy-cowork." >&2
      exit 1
    fi
  else
    echo "==> Installing agy-workflow@agy-cowork..."
    if ! claude plugin install agy-workflow@agy-cowork </dev/null; then
      echo "Error: failed to install agy-workflow@agy-cowork." >&2
      exit 1
    fi
  fi

  if [ "$install_sp" -eq 1 ]; then
    install_superpowers "$marketplaces_json" "$plugins_json"
  fi

  if [ "$turn_on" -eq 1 ]; then
    echo "==> Enabling agy-workflow..."
    mkdir -p "$HOME/.claude"
    touch "$HOME/.claude/agy-workflow.on"
    echo "agy-workflow: ON"
  fi

  echo "==> Checking for Antigravity (agy) CLI..."
  if ! command -v agy >/dev/null 2>&1; then
    echo "WARNING: Antigravity 'agy' CLI not found on PATH." >&2
    echo "  Install Antigravity, put 'agy' on your PATH, sign in, and check: agy --version" >&2
  fi

  echo "==> Next steps:"
  echo "  - Restart Claude Code so the plugin's skill and SessionStart hook load cleanly."
  if [ "$turn_on" -eq 0 ]; then
    echo "  - Run /agy-workflow on"
  fi
  echo "  - Run /agy-workflow status"
}

main "$@"
