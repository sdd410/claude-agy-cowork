#!/bin/bash
# SessionStart: inject the agy-workflow instruction only when the switch is ON.
[ -f "$HOME/.claude/agy-workflow.on" ] || exit 0
cat <<'JSON'
{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"AGY-WORKFLOW IS ON. For any build/implementation work this session: invoke the `agy-workflow` skill and follow it. Claude does brainstorming, design, plans, task breakdown and review (superpowers skills); Antigravity (`agy`, via the `agy-workflow` skill's `agy-delegate` script) does the implementation. Claude must not write implementation code itself while this is ON. Toggle with `/agy-workflow off` (or `/agy-workflow status`)."}}
JSON
