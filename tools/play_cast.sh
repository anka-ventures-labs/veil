#!/bin/sh
# Private developer build. Keep both the actor files and the Web page local.
#   sh tools/play_cast.sh --squad              the faces of Eli's squad, and nobody else's, for the ordinary game:
#                                              after it `sh tools/play.sh` shows them, also after an update
#   sh tools/play_cast.sh --squad --from DIR   the same from packs that were made before, nothing is downloaded
set -eu
cd "$(dirname "$0")/.."
export VEIL_CAST_DIR="${VEIL_CAST_DIR:-$PWD/build/cast32/packs}"
case "${1:-}" in
    --web|--benchmark|--prepare|--squad|'') ;;
    *) echo "Usage: sh tools/play_cast.sh [--prepare|--squad [--from DIR]|--web [--mobile]|--benchmark]" >&2; exit 2 ;;
esac
if [ "${1:-}" = --squad ] && [ "${2:-}" = --from ]; then
    exec python3 -B tools/workshop/cast32/build.py --squad --from "$3"
fi
if [ ! -f "$VEIL_CAST_DIR/index.json" ]; then
    sh tools/play.sh check >&2
fi
if [ "${1:-}" = --squad ]; then exec python3 -B tools/workshop/cast32/build.py "$@"; fi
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
