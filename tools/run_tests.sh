#!/bin/bash
# Runs test scenes side by side: tools/run_tests.sh hud_flow_test shortcut_test ... (GODOT, T seconds each, J at a time)
export G=${GODOT:-godot} T=${T:-100}
printf "%s\n" "$@" | xargs -P ${J:-2} -I{} bash -c 'o=$(XDG_DATA_HOME=$(mktemp -d) timeout $T "$G" --headless --path . --fixed-fps 60 res://tests/{}.tscn 2>&1); echo "== {} exit $? $(grep -c ^PASS <<<"$o") pass"; grep -E "^FAIL|SCRIPT ERROR" <<<"$o"'
