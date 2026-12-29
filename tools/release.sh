#!/bin/sh
# Builds the game to hand out: tools/release.sh mac|web|windows|linux OUT
# Works on a copy outside the checkout, since Mac and web need other texture
# imports than the editor does. Needs Godot 4.7.2 as $GODOT, in /Applications or on PATH, with
# its export templates installed; web also Python with Pillow.
# The first Mac build converts every texture for Apple chips: allow an hour.
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
kind=$1
out=$2
case $kind in
	mac) preset=macOS; file=Veil-macOS.zip ;;
	web) preset=Web; file=index.html ;;
	windows) preset="Windows Desktop"; file=Veil.exe ;;
	linux) preset=Linux; file=Veil.x86_64 ;;
	*) echo "tools/release.sh mac|web|windows|linux OUT"; exit 1 ;;
esac
[ -n "$out" ] || { echo "Where to? tools/release.sh $kind OUT"; exit 1; }
mkdir -p "$out"
out=$(cd "$out" && pwd)
# Keep native imports between builds. A web build uses a disposable copy;
# on APFS clone tracked files by directory without duplicating their data.
copy=${VEIL_RELEASE:-$HOME/.cache/veil-release}/$kind
if [ "$kind" = web ]; then
	copy=$(mktemp -d "${TMPDIR:-/tmp}/veil-web.XXXXXX")
	trap 'find "$copy" -depth -delete' EXIT
fi
mkdir -p "$copy"
if [ "$kind" = web ] && [ "$(uname)" = Darwin ]; then
	(cd "$here" && git ls-files -z -- . | python3 -c '
import itertools, os, subprocess, sys
for folder, files in itertools.groupby(sys.stdin.buffer.read().decode().strip("\0").split("\0"), os.path.dirname):
    to = os.path.join(sys.argv[1], folder)
    os.makedirs(to, exist_ok=True)
    subprocess.run(["cp", "-cp", *files, to], check=True)
' "$copy")
	if [ -d "$here/.godot/imported" ]; then
		mkdir -p "$copy/.godot"
		cp -cpR "$here/.godot/imported" "$copy/.godot/"
	fi
else
	(cd "$here" && git ls-files -z -- . | tar -cf - --null -T -) | tar -xf - -C "$copy"
	if [ "$kind" = web ] && [ -d "$here/.godot/imported" ]; then
		mkdir -p "$copy/.godot"
		cp -r --reflink=auto "$here/.godot/imported" "$copy/.godot/"
	fi
fi
[ -f "$copy/project.godot" ] && [ -f "$copy/people/v25/lead_body.res" ] || {
	echo "Missing tracked project files in release copy" >&2
	exit 1
}
[ $kind = mac ] && sed -i.old 's/import_etc2_astc=false/import_etc2_astc=true/' "$copy/project.godot"
if [ "$kind" = web ] && [ -n "${VEIL_CAST_DIR:-}" ]; then
	cp "$VEIL_CAST_DIR/index.json" "$copy/people/v32/installed.json"
fi
if [ "$kind" = web ] && [ "${VEIL_WEB_MOBILE:-}" = 1 ]; then
	# Export one GPU texture family per pack. A phone should never have to
	# download the desktop version of every texture as well as its own.
	sed -i.old 's/import_etc2_astc=false/import_etc2_astc=true/' "$copy/project.godot"
	sed -i.old 's|for_desktop=true|for_desktop=false|;s|for_mobile=false|for_mobile=true|' "$copy/export_presets.cfg"
fi
[ $kind = web ] && python3 "$here/tools/lighter.py" "$copy"
export VEIL_GODOT_PROJECT="$copy"
bash "$here/tools/godot.sh" --headless --import > "$copy/import.log" 2>&1 || { tail -20 "$copy/import.log"; exit 1; }
if [ "$kind" = web ]; then
	df -h "$out"
	if [ "$(df -Pk "$out" | awk 'END {print $4}')" -lt 1310720 ]; then
		echo "Less than 1.25 GiB free after import. Stopping before the Web export." >&2
		exit 1
	fi
fi
bash "$here/tools/godot.sh" --headless --export-release "$preset" "$out/$file" > "$copy/export.log" 2>&1 || { tail -30 "$copy/export.log"; exit 1; }
# Godot may end well without having written anything.
[ -s "$out/$file" ] || { grep -A6 ERROR "$copy/export.log"; exit 1; }
if [ "$kind" = web ]; then
	for script in renderer occlusion courier steady; do cp "$here/tools/web/$script.js" "$out/"; done
	# Direct exports can be served uncompressed, before pack.mjs splits the PCK.
	echo "window.veilPieces = [];" > "$out/pieces.js"
fi
ls -l "$out"
