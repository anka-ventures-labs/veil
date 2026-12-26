#!/bin/sh
# Parse errors in every script. Nothing printed is good. Also makes the .uid files of new scripts.
#   sh tools/workshop/lint.sh
cd "$(dirname "$0")/../.." || exit 1
# Godot itself: tools/godot.sh lets one run at a time.
[ -n "${GODOT:-}" ] || GODOT=$(command -v godot || ls -d /Applications/Godot*.app/Contents/MacOS/Godot | tail -1)
export GODOT
[ -x "$GODOT" ] || { echo "Set GODOT to Godot 4.7.2."; exit 1; }
"$GODOT" --path . --headless --import 2>&1 | grep -E 'Parse Error|SCRIPT ERROR' | sort -u | head
git ls-files -co --exclude-standard '*.gd' | sort -u | grep -E '^(game|ui|people|animals|places|world|tests|tools)/' | xargs -P 4 -I{} sh -c '[ -f "{}" ] && "$GODOT" --headless --check-only --script "res://{}" 2>&1 | grep -A1 "Parse Error" | sed "s|^|{}: |"' | sort -u | head -30
exit 0
