#!/bin/bash
# Several suites of tests at the same time, each with a home of its own.
#   bash tools/workshop/suites.sh fight street+ capital+_map,_legs
# `+` plays it in the real city, and what follows are its arguments. AT_ONCE=4 and LIMIT=1500 (seconds) can be set.
# A suite without "held" and without a failure ran out of time: play it again alone.
cd "$(dirname "$0")/../.." || exit 1
# Godot itself: tools/godot.sh lets one run at a time.
[ -n "${GODOT:-}" ] || GODOT=$(command -v godot || ls -d /Applications/Godot*.app/Contents/MacOS/Godot | tail -1)
export GODOT
[ -x "$GODOT" ] || { echo "Set GODOT to Godot 4.7.2."; exit 1; }
mkdir -p .godot/suites
one() {
	local t=$1 name=${1%%+*} world="" home log
	case $t in *+*) world="world $(echo "${t#*+}" | tr , ' ')" ;; esac
	home=$(mktemp -d "${TMPDIR:-/tmp}/veil-test.XXXXXX"); log=.godot/suites/$t.log
	mkdir -p "$home/.local/share" "$home/.config" "$home/Library/Application Support"
	# shellcheck disable=SC2086
	HOME=$home XDG_DATA_HOME=$home/.local/share XDG_CONFIG_HOME=$home/.config perl -e 'alarm shift; exec @ARGV' "${LIMIT:-1500}" \
		"$GODOT" --path . --headless --fixed-fps 60 --script "res://tests/game_$name.gd" -- $world > "$log" 2>&1
	rm -rf "$home"
	echo "$t: $(grep -E 'held, [0-9]+ did' "$log" | tail -1) $(grep -c '^PASS' "$log") PASS, $(grep -c 'SCRIPT ERROR' "$log") script errors"
	grep -E '^  FAIL|^FAIL' "$log" | cut -c1-300 | head -8
}
export -f one
printf '%s\n' "$@" | xargs -P "${AT_ONCE:-4}" -I{} bash -c 'one {}'
