#!/bin/sh
# Private developer build. Keep both the actor files and the Web page local.
set -eu
cd "$(dirname "$0")/.."
export VEIL_CAST_DIR="${VEIL_CAST_DIR:-$PWD/build/cast32/packs}"
case "${1:-}" in
    --web|--benchmark|--prepare|'') ;;
    *) echo "Usage: sh tools/play_cast.sh [--prepare|--web [--mobile]|--benchmark]" >&2; exit 2 ;;
esac
if [ ! -f "$VEIL_CAST_DIR/index.json" ]; then
    sh tools/play.sh check >&2
fi
python3 -B tools/workshop/cast32/build.py >&2
case "${1:-}" in
    --prepare) exit 0 ;;
    --web) folder=Veil-cast-browser
           if [ "${2:-}" = --mobile ]; then folder=Veil-mobile-cast-browser; fi
           export VEIL_BROWSER="${VEIL_BROWSER:-$HOME/$folder}"
           shift; exec sh tools/play_web.sh "$@" ;;
    --benchmark) exec sh tools/play_web.sh "$@" ;;
    *) exec sh tools/play.sh stay ;;
esac
