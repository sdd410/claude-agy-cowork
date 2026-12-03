Output assets/demo.gif

Set Shell "bash"
Set FontSize 18
Set Width 1200
Set Height 700
Set Theme "Catppuccin Mocha"
Set TypingSpeed 40ms

Hide
Type `export D="$(cd /tmp && pwd -P)/agy-demo"; DEMO_ROOT="$D" bash demo/setup.sh`
Enter
Sleep 1s
Type "export PS1='$ '"
Enter
Type "S=plugins/agy-workflow/skills/agy-workflow/scripts"
Enter
Type "clear"
Enter
Sleep 500ms
Show

Type "# 1. Turn the workflow on"
Enter
Sleep 500ms
Type "HOME=$D/home $S/agy-mode on"
Enter
Sleep 1s
Type "HOME=$D/home $S/agy-mode status"
Enter
Sleep 1500ms

Type "# 2. Every new Claude Code session now gets this reminder"
Enter
Sleep 500ms
Type "HOME=$D/home plugins/agy-workflow/hooks/session-start.sh | python3 -m json.tool | head -n 8"
Enter
Sleep 2s

Type "# 3. Claude wrote a brief; agy builds it"
Enter
Sleep 500ms
Type "cat $D/task-1-greet.md"
Enter
Sleep 2s
Type "$S/agy-delegate $D/project $D/task-1-greet.md low"
Enter
Sleep 6s
# agy's working time is cut from the recording; the run itself is real
Hide
Wait+Line@10m /^\$ ?$/
Sleep 2s
Show
Sleep 5s

Type "# 4. Claude reviews: checks the files and runs the tests itself"
Enter
Sleep 500ms
Type "cd $D/project && ls && python3 test_greet.py"
Enter
Sleep 3s
