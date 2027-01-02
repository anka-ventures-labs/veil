#!/bin/sh
# Plays the game's tests, each in its own process and away from real saves.
#   sh tests/check.sh            default regression pass
#   sh tests/check.sh watch      only tests/game_watch.gd
#   sh tests/check.sh palace frontier fieldbook visits mastery practice
#   PLACE=world sh tests/check.sh   in the real city instead of the greybox
# Works on macOS and Linux. Uses tools/godot.sh, or `godot` where that cannot.
set -u
cd "$(dirname "$0")/.."
mkdir -p .godot
home="$(mktemp -d "${TMPDIR:-/tmp}/veil-test.XXXXXX")"
trap 'rm -r "$home"' EXIT INT TERM
suites="${*:-place country body arms watch ghost social story campaign guide fight flow practice touch brawls revision street places regard hours acts act3 act4 endings breakin riding saves craft slice budget glyphs}"
bad=0
for suite in $suites; do
	case "$suite" in
		''|*[!a-z0-9_]*) echo "Invalid suite: $suite" >&2; exit 2 ;;
	esac
	if [ ! -f "tests/game_$suite.gd" ]; then echo "Unknown suite: $suite" >&2; exit 2; fi
	set -- ${PLACE:-}
	# These chapter scripts treat any argument as a list of selected scenarios.
	if [ "${PLACE:-}" = world ]; then
		case "$suite" in
			palace) set -- world return cross older paths air ;;
			frontier) set -- world meet coat old keep march west ride shoulder care line ;;
		esac
	fi
	echo "== $suite"
	log="$home/$suite.log"
	# A home of its own: what one suite saves is not there for the next.
	own="$home/$suite"
	mkdir -p "$own/Library/Application Support" "$own/.config" "$own/.local/share"
	HOME="$own" XDG_DATA_HOME="$own/.local/share" XDG_CONFIG_HOME="$own/.config" \
		bash tools/godot.sh --headless --fixed-fps 60 --script "res://tests/game_$suite.gd" -- "$@" >"$log" 2>&1
	code=$?
	grep -v -e '^Godot Engine' -e '^$' "$log" | head -200
	# The count of a longer suite comes after them.
	grep -v -e '^Godot Engine' -e '^$' "$log" | tail -n +201 | grep -E '^[0-9]+ held, ' | tail -1
	if [ $code -ne 0 ] || grep -q 'SCRIPT ERROR' "$log"; then
		# A long suite says what went wrong after the 200 lines shown above.
		grep -v -e '^Godot Engine' -e '^$' "$log" | tail -n +201 | grep -A 4 -E 'FAIL|WRONG|ERROR|[0-9]+ held, ' | head -120
		echo "== $suite did not pass"
		bad=1
	fi
done
exit $bad
