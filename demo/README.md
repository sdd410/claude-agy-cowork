# Terminal Demo

Records a live `agy-workflow` run into `assets/demo.gif`:
1. Turns on `agy-mode` in an isolated `$HOME` and prints the `SessionStart` hook JSON.
2. Delegates `task-1-greet.md` to `agy` via `agy-delegate` in a scratch git repo.
3. Checks the generated files and runs `python3 test_greet.py` to verify the build.

This is a real run: `agy` actually executes during recording. The minutes agy spends working are cut from the GIF (the tape hides them until the shell prompt returns).
Re-record from repo root (requires `agy` installed and signed in): `brew install vhs && vhs demo/demo.tape`
