#!/bin/sh
# Build only. tools/play_web.sh builds and opens the result.
set -eu
cd "$(dirname "$0")/../.."
bundle=${VEIL_BROWSER:-"$HOME/Veil-browser"}
tmp=$(mktemp -d "${TMPDIR:-/tmp}/veil-page.XXXXXX")
trap 'find "$tmp" -depth -delete' EXIT
df -h "$tmp"
need=3145728
if [ "$(uname)" = Darwin ] && [ -d .godot/imported ]; then need=2097152; fi
if [ "$(df -Pk "$tmp" | awk 'END {print $4}')" -lt "$need" ]; then
	echo "Allow $((need / 1048576)) GiB free for the Web export." >&2
	exit 1
fi
if [ "${VEIL_WEB_MOBILE:-}" = 1 ]; then
	bundle=${VEIL_BROWSER:-"$HOME/Veil-mobile-browser"}
fi
sh tools/release.sh web "$tmp/export"
node tools/web/pack.mjs "$tmp/export" "$tmp/packed" --lean
mkdir -p "$bundle"
cp tools/web/serve.mjs tools/web/publish.mjs "$bundle/"
if [ "${VEIL_WEB_MOBILE:-}" != 1 ]; then
	cp "tools/web/Play Veil.command" "$bundle/"
	chmod +x "$bundle/Play Veil.command"
fi
if [ -n "${VEIL_CAST_DIR:-}" ]; then
	python3 -B tools/workshop/cast32/build.py --stage "$bundle/page"
fi
node tools/web/publish.mjs "$tmp/packed" "$bundle/page" --lean
if [ "${VEIL_WEB_MOBILE:-}" = 1 ]; then
	echo "Mobile Web build for browsers supporting ASTC and ETC2"
else
	echo "$bundle/Play Veil.command"
fi
