#!/bin/sh
# Builds the game to hand out: tools/release.sh mac|web|windows|linux OUT
# Works on a copy outside the checkout, since Mac and web need other texture
# imports than the editor does. Needs Godot 4.7.2 as $GODOT, in /Applications or on PATH, with
# its export templates installed; web also Python with Pillow.
# The first Mac build converts every texture for Apple chips: allow an hour.
set -e
here=$(cd "$(dirname "$0")/.." && pwd)
godot=${GODOT:-/Applications/Godot 4.7.2.app/Contents/MacOS/Godot}
[ -x "$godot" ] || godot=$(command -v godot)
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
# Kept between builds, so that only what changed is imported again.
copy=${VEIL_RELEASE:-$HOME/.cache/veil-release}/$kind
mkdir -p "$copy"
(cd "$here" && git ls-files -z | tar -cf - --null -T -) | tar -xf - -C "$copy"
[ $kind = mac ] && sed -i.old 's/import_etc2_astc=false/import_etc2_astc=true/' "$copy/project.godot"
[ $kind = web ] && python3 "$here/tools/lighter.py" "$copy"
"$godot" --headless --path "$copy" --import > "$copy/import.log" 2>&1 || { tail -20 "$copy/import.log"; exit 1; }
"$godot" --headless --path "$copy" --export-release "$preset" "$out/$file" > "$copy/export.log" 2>&1 || true
# Godot may end well without having written anything.
[ -s "$out/$file" ] || { grep -A6 ERROR "$copy/export.log"; exit 1; }
ls -l "$out"
