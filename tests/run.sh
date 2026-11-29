#!/usr/bin/env bash
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PASS_COUNT=0
FAIL_COUNT=0
TMPDIRS=()

cleanup() {
  if [ "${#TMPDIRS[@]}" -gt 0 ]; then
    for d in "${TMPDIRS[@]}"; do
      [ -n "$d" ] && rm -rf "$d"
    done
  fi
}
trap cleanup EXIT

new_tmp() {
  local d
  d="$(mktemp -d)"
  TMPDIRS+=("$d")
  printf '%s\n' "$d"
}

pass() {
  echo "PASS: $1"
  PASS_COUNT=$((PASS_COUNT + 1))
}

fail() {
  echo "FAIL: $1" >&2
  FAIL_COUNT=$((FAIL_COUNT + 1))
}

echo "=== 1. JSON validation ==="
for json_file in \
  "$REPO_ROOT/.claude-plugin/marketplace.json" \
  "$REPO_ROOT/plugins/agy-workflow/.claude-plugin/plugin.json" \
  "$REPO_ROOT/plugins/agy-workflow/hooks/hooks.json"
do
  rel="${json_file#$REPO_ROOT/}"
  if [ -f "$json_file" ] && python3 -m json.tool "$json_file" >/dev/null 2>&1; then
    pass "JSON valid: $rel"
  else
    fail "JSON valid: $rel"
  fi
done

echo "=== 2. agy-mode tests ==="
AGY_MODE="$REPO_ROOT/plugins/agy-workflow/skills/agy-workflow/scripts/agy-mode"
HOME_MODE="$(new_tmp)"
if [ ! -x "$AGY_MODE" ]; then
  fail "agy-mode exists and is executable"
else
  out="$(HOME="$HOME_MODE" "$AGY_MODE" status 2>&1)"
  if [ "$out" = "agy-workflow: OFF" ]; then
    pass "agy-mode status initially OFF"
  else
    fail "agy-mode status initially OFF (got: $out)"
  fi

  out="$(HOME="$HOME_MODE" "$AGY_MODE" on 2>&1)"
  if [ "$out" = "agy-workflow: ON" ] && [ -f "$HOME_MODE/.claude/agy-workflow.on" ]; then
    pass "agy-mode on creates flag and prints ON"
  else
    fail "agy-mode on creates flag and prints ON (got: $out)"
  fi

  out="$(HOME="$HOME_MODE" "$AGY_MODE" status 2>&1)"
  if [ "$out" = "agy-workflow: ON" ]; then
    pass "agy-mode status reports ON"
  else
    fail "agy-mode status reports ON (got: $out)"
  fi

  out="$(HOME="$HOME_MODE" "$AGY_MODE" off 2>&1)"
  if [ "$out" = "agy-workflow: OFF" ] && [ ! -e "$HOME_MODE/.claude/agy-workflow.on" ]; then
    pass "agy-mode off removes flag and prints OFF"
  else
    fail "agy-mode off removes flag and prints OFF (got: $out)"
  fi

  HOME="$HOME_MODE" "$AGY_MODE" bogus >/dev/null 2>&1
  rc=$?
  if [ "$rc" -eq 2 ]; then
    pass "agy-mode bad arg exits 2"
  else
    fail "agy-mode bad arg exits 2 (got: $rc)"
  fi
fi

echo "=== 3. session-start.sh tests ==="
SESSION_HOOK="$REPO_ROOT/plugins/agy-workflow/hooks/session-start.sh"
HOME_HOOK="$(new_tmp)"
if [ ! -x "$SESSION_HOOK" ]; then
  fail "session-start.sh exists and is executable"
else
  out="$(HOME="$HOME_HOOK" "$SESSION_HOOK" 2>&1)"
  rc=$?
  if [ "$rc" -eq 0 ] && [ -z "$out" ]; then
    pass "session-start.sh with flag absent prints nothing and exits 0"
  else
    fail "session-start.sh with flag absent (rc=$rc, out=$out)"
  fi

  mkdir -p "$HOME_HOOK/.claude"
  touch "$HOME_HOOK/.claude/agy-workflow.on"
  out="$(HOME="$HOME_HOOK" "$SESSION_HOOK" 2>/dev/null)"
  rc=$?
  if [ "$rc" -eq 0 ] && printf '%s' "$out" | python3 -c '
import json, sys
data = json.load(sys.stdin)
hook_out = data["hookSpecificOutput"]
assert hook_out["hookEventName"] == "SessionStart", hook_out
ctx = hook_out["additionalContext"]
assert "AGY-WORKFLOW IS ON" in ctx, ctx
assert "~/.claude/bin" not in ctx, ctx
' 2>/dev/null; then
    pass "session-start.sh with flag present outputs valid SessionStart JSON"
  else
    fail "session-start.sh with flag present (rc=$rc, out=$out)"
  fi
fi

echo "=== 4. agy-delegate tests ==="
AGY_DELEGATE="$REPO_ROOT/plugins/agy-workflow/skills/agy-workflow/scripts/agy-delegate"
HOME_DEL_ERR="$(new_tmp)"
if [ ! -x "$AGY_DELEGATE" ]; then
  fail "agy-delegate exists and is executable"
else
  HOME="$HOME_DEL_ERR" "$AGY_DELEGATE" >/dev/null 2>&1
  rc=$?
  if [ "$rc" -eq 2 ]; then
    pass "agy-delegate missing args exits 2"
  else
    fail "agy-delegate missing args exits 2 (got: $rc)"
  fi

  HOME="$HOME_DEL_ERR" "$AGY_DELEGATE" "/nonexistent-dir-$$" "/nonexistent-brief" >/dev/null 2>&1
  rc=$?
  if [ "$rc" -eq 2 ]; then
    pass "agy-delegate non-existent dir exits 2"
  else
    fail "agy-delegate non-existent dir exits 2 (got: $rc)"
  fi

  HOME_NO_AGY="$(new_tmp)"
  WORKDIR_1="$(new_tmp)"
  BRIEF_1="$WORKDIR_1/brief.md"
  printf 'Implement feature X\n' > "$BRIEF_1"
  out="$(HOME="$HOME_NO_AGY" PATH="/usr/bin:/bin" "$AGY_DELEGATE" "$WORKDIR_1" "$BRIEF_1" 2>&1)"
  rc=$?
  if [ "$rc" -eq 127 ] && printf '%s' "$out" | grep -q "Install Antigravity"; then
    pass "agy-delegate missing agy exits 127 with Install Antigravity message"
  else
    fail "agy-delegate missing agy (rc=$rc, out=$out)"
  fi

  HOME_STUB="$(new_tmp)"
  WORKDIR_2="$(new_tmp)"
  STUB_BIN="$(new_tmp)"
  CAPTURE_DIR="$(new_tmp)"
  BRIEF_2="$WORKDIR_2/task-1-test.md"
  printf 'Build the widget cleanly.\n' > "$BRIEF_2"

  cat > "$STUB_BIN/agy" <<STUB
#!/usr/bin/env bash
pwd > "$CAPTURE_DIR/pwd.txt"
printf '%s\n' "\$@" > "$CAPTURE_DIR/args.txt"
echo "stub agy output"
exit 3
STUB
  chmod +x "$STUB_BIN/agy"

  out="$(HOME="$HOME_STUB" PATH="$STUB_BIN:/usr/bin:/bin" "$AGY_DELEGATE" "$WORKDIR_2" "$BRIEF_2" 2>&1)"
  rc=$?
  if [ "$rc" -eq 3 ]; then
    pass "agy-delegate propagates agy exit code 3"
  else
    fail "agy-delegate propagates agy exit code 3 (got: $rc, out=$out)"
  fi

  if [ -f "$CAPTURE_DIR/pwd.txt" ] && [ "$(cd "$WORKDIR_2" && pwd -P)" = "$(cd "$(cat "$CAPTURE_DIR/pwd.txt")" && pwd -P)" ]; then
    pass "agy-delegate runs stub agy inside workdir"
  else
    fail "agy-delegate runs stub agy inside workdir"
  fi

  if [ -f "$CAPTURE_DIR/args.txt" ] && python3 -c '
import sys
args_path = sys.argv[1]
text = open(args_path).read()
assert "-p\n" in text, text
assert "Build the widget cleanly." in text, text
assert "--effort\nhigh\n" in text, text
' "$CAPTURE_DIR/args.txt" 2>/dev/null; then
    pass "agy-delegate passes -p, brief text, and --effort high"
  else
    fail "agy-delegate passes -p, brief text, and --effort high"
  fi

  log_count="$(find "$HOME_STUB/.claude/agy-logs" -maxdepth 1 -type f -name '*.log' 2>/dev/null | wc -l | tr -d ' ')"
  if [ "$log_count" -ge 1 ]; then
    pass "agy-delegate creates log file in \$HOME/.claude/agy-logs/"
  else
    fail "agy-delegate creates log file in \$HOME/.claude/agy-logs/ (found: $log_count)"
  fi
fi

echo "=== 5. SKILL.md checks ==="
SKILL_MD="$REPO_ROOT/plugins/agy-workflow/skills/agy-workflow/SKILL.md"
if [ -f "$SKILL_MD" ] && python3 -c '
import sys
text = open(sys.argv[1]).read()
assert text.startswith("---\n"), "missing frontmatter start"
fm = text.split("---\n", 2)[1]
assert "name: agy-workflow" in fm, fm
assert "${CLAUDE_SKILL_DIR}/scripts/agy-delegate" in text
assert "~/.claude/bin" not in text
' "$SKILL_MD" 2>/dev/null; then
  pass "SKILL.md frontmatter, script path, and no ~/.claude/bin"
else
  fail "SKILL.md frontmatter, script path, and no ~/.claude/bin"
fi

echo "=== 6. Script permissions and bash -n ==="
for script in \
  "$REPO_ROOT/plugins/agy-workflow/skills/agy-workflow/scripts/agy-mode" \
  "$REPO_ROOT/plugins/agy-workflow/skills/agy-workflow/scripts/agy-delegate" \
  "$REPO_ROOT/plugins/agy-workflow/hooks/session-start.sh" \
  "$REPO_ROOT/tests/run.sh"
do
  rel="${script#$REPO_ROOT/}"
  if [ -x "$script" ] && bash -n "$script"; then
    pass "executable + bash -n: $rel"
  else
    fail "executable + bash -n: $rel"
  fi
done

echo "=== 7. No email addresses in repo ==="
email_matches="$(grep -rnE --exclude-dir=.git '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}' "$REPO_ROOT" || true)"
if [ -z "$email_matches" ]; then
  pass "no email addresses found in repo"
else
  fail "email address found in repo: $email_matches"
fi

echo ""
echo "Summary: $PASS_COUNT passed, $FAIL_COUNT failed"
[ "$FAIL_COUNT" -eq 0 ]
