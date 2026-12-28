#!/bin/bash
# Runs the pinned Godot on this project, one process at a time.
#   tools/godot.sh --headless --script res://tests/x.gd
# Several people or agents may share this checkout and this Mac. Two Godots
# importing at once corrupt .godot, and two drawing at once spoil timings.
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-/Applications/Godot 4.7.2.app/Contents/MacOS/Godot}"
[ -x "$GODOT" ] || GODOT="$(command -v godot)"
lock=.godot/run.lock
mkdir -p .godot
until mkdir "$lock" 2>/dev/null; do
	owner=$(cat "$lock/pid" 2>/dev/null || echo "")
	# After a restart the number may belong to something else entirely.
	if [ -n "$owner" ] && ! ps -p "$owner" -o command= 2>/dev/null | grep -q "godot.sh"; then rm -f "$lock/pid"; rmdir "$lock" 2>/dev/null; continue; fi
	sleep 0.5
done
echo $$ > "$lock/pid"
trap 'rm -f "$lock/pid"; rmdir "$lock" 2>/dev/null' EXIT INT TERM
"$GODOT" --path "${VEIL_GODOT_PROJECT:-.}" "$@"
