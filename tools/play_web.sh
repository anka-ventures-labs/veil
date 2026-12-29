#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
if [ "${1:-}" = --mobile ]; then
	shift
	export VEIL_WEB_MOBILE=1
fi
if [ "${VEIL_WEB_MOBILE:-}" = 1 ]; then
	export VEIL_BROWSER="${VEIL_BROWSER:-$HOME/Veil-mobile-browser}"
fi
if [ "${1:-}" = --benchmark ]; then
	shift
	# Keep the player's launcher, local server and save origin untouched.
	export VEIL_BROWSER="${VEIL_BENCH_DIR:-$PWD/build/web-benchmark}"
	sh tools/web/build.sh >&2
	exec node tools/web/bench.mjs --page "$VEIL_BROWSER/page" --practice "$@"
fi
sh tools/web/build.sh
if [ "${VEIL_WEB_MOBILE:-}" = 1 ]; then
	# Keep private assets on loopback unless the owner chooses a host explicitly.
	exec node tools/web/serve.mjs "$VEIL_BROWSER/page" --port 8768 --host "${VEIL_HOST:-127.0.0.1}"
fi
exec "${VEIL_BROWSER:-$HOME/Veil-browser}/Play Veil.command" "$@"
