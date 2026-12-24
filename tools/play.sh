#!/bin/sh
# Prepares the artwork, makes sure that all of it is there, and starts the game:
#   sh tools/play.sh
# The first time takes ten minutes or more, afterwards seconds. "sh tools/play.sh check" only prepares.
cd "$(dirname "$0")/.." || exit 1
godot=
for app in "$GODOT" /Applications/Godot*.app/Contents/MacOS/Godot "$HOME"/Applications/Godot*.app/Contents/MacOS/Godot \
	"$HOME"/Downloads/Godot*.app/Contents/MacOS/Godot "$(command -v godot)"; do
	[ -x "$app" ] || continue
	case $("$app" --version 2>/dev/null) in
		4.7.2.*) godot=$app; break ;;
		*) other="$other
  $app: $("$app" --version 2>/dev/null)" ;;
	esac
done
if [ -z "$godot" ]; then
	echo "Godot 4.7.2 was not found.${other:+ Other versions:$other}"
	echo "Get it from https://godotengine.org/download/archive/4.7.2-stable/ and put it in Applications."
	exit 1
fi
echo "Using $godot"

# Every file that the import notes promise and that is not there.
missing() {
	git ls-files '*.import' | while IFS= read -r note; do
		sed -n 's/^dest_files=//p' "$note" | grep -o 'res://[^"]*' | sed 's|^res://||' | while IFS= read -r made; do
			[ -s "$made" ] || echo "$made"
		done
	done
}

mkdir -p .godot
for try in 1 2; do
	left=$(missing | grep -c .)
	[ "$left" = 0 ] && [ -f .godot/global_script_class_cache.cfg ] && break
	echo "Preparing artwork, $left files to go. Close Godot's own window meanwhile. This can take ten minutes or more."
	"$godot" --headless --path . --import > .godot/play.log 2>&1
done
# Quick when nothing has changed since.
"$godot" --headless --path . --import > .godot/play.log 2>&1
left=$(missing | grep -c .)
if [ "$left" != 0 ]; then
	echo "$left files could not be prepared:"
	missing | head -5
	echo "The last words of .godot/play.log:"
	tail -15 .godot/play.log
	exit 1
fi
echo "All artwork is ready."
[ "$1" = check ] || exec "$godot" --path .
