#!/usr/bin/env bash
set -euo pipefail

DEMO_ROOT="${DEMO_ROOT:-/tmp/agy-demo}"

if [ -z "${DEMO_ROOT}" ] || [ "${DEMO_ROOT}" = "/" ]; then
  echo "Refusing unsafe DEMO_ROOT: '${DEMO_ROOT}'" >&2
  exit 1
fi

rm -rf -- "${DEMO_ROOT}"
mkdir -p -- "${DEMO_ROOT}/home" "${DEMO_ROOT}/project"

git -C "${DEMO_ROOT}/project" -c init.defaultBranch=main init -q
printf '# greet\n' > "${DEMO_ROOT}/project/README.md"
git -C "${DEMO_ROOT}/project" add README.md
git -C "${DEMO_ROOT}/project" -c user.name="demo" -c user.email="demo" commit -q -m "Initial commit"

cat <<'EOF' > "${DEMO_ROOT}/task-1-greet.md"
Create greet.py with a function greet(name) returning 'Hello, <name>!' and a test_greet.py using plain `assert` that runs with `python3 test_greet.py` and prints 'ok'. Run it. Do not commit. Keep it tiny.
EOF
