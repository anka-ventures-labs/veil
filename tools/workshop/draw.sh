#!/bin/sh
# Pictures without a screen or a graphics card, drawn by software Vulkan (Linux, with xvfb and lavapipe). Slow, and
# some 7 GB in the real city: one at a time.
#   sh tools/workshop/draw.sh guide_views OUT Low hiding
#   sh tools/workshop/draw.sh scene_views OUT world Low su_yes#1
cd "$(dirname "$0")/../.." || exit 1
# Godot itself: tools/godot.sh lets one run at a time.
[ -n "${GODOT:-}" ] || GODOT=$(command -v godot || ls -d /Applications/Godot*.app/Contents/MacOS/Godot | tail -1)
export GODOT
[ -x "$GODOT" ] || { echo "Set GODOT to Godot 4.7.2."; exit 1; }
view=$1; shift
mkdir -p .godot/suites "$1"
VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/usr/share/vulkan/icd.d/lvp_icd.json} timeout "${LIMIT:-900}" xvfb-run -a -s "-screen 0 1280x720x24" \
	"$GODOT" --path . --fixed-fps 60 --audio-driver Dummy --script "res://tests/$view.gd" -- "$@" > .godot/suites/draw.log 2>&1
echo "exit $?"; grep -E 'SCRIPT ERROR|drew' .godot/suites/draw.log | head -20
