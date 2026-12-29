#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
if [ "${1:-}" = --benchmark ]; then
	shift
	# Keep the player's launcher, local server and save origin untouched.
	export VEIL_BROWSER="${VEIL_BENCH_DIR:-$PWD/build/web-benchmark}"
	sh tools/web/build.sh >&2
	exec node tools/web/bench.mjs --page "$VEIL_BROWSER/page" --practice "$@"
fi
sh tools/web/build.sh
exec "${VEIL_BROWSER:-$HOME/Veil-browser}/Play Veil.command" "$@"
