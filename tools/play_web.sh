#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
sh tools/web/build.sh
exec "${VEIL_BROWSER:-$HOME/Veil-browser}/Play Veil.command" "$@"
