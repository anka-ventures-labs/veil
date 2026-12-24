#!/bin/sh
# Prepares the artwork, makes sure that all of it is there, and starts the game:
#   sh tools/play.sh
# The first time takes ten minutes or more, afterwards seconds. It updates itself. "check" after it only
# prepares, and "stay" plays what is here.
cd "$(dirname "$0")/.." || exit 1

# Fetches the newest version first, unless something was changed here by hand.
# Godot writes small notes (.uid, .import) beside new files; where the newest
# version brings its own, ours make way, or git would refuse.
if [ "$1" = stay ] || [ "$1" = check ] || ! git rev-parse -q --verify '@{u}' >/dev/null 2>&1; then :
elif ! git diff --quiet HEAD 2>/dev/null; then
	echo "Not updating, because files here were changed by hand:"
	git diff --name-only HEAD | head -5
else
	if git fetch -q 2>/dev/null; then
		if ! git merge-base --is-ancestor '@{u}' HEAD; then
			echo "Updating to the newest version."
			git ls-files --others --exclude-standard | grep -E '\.(uid|import)$' | while IFS= read -r note; do
				git cat-file -e "@{u}:$note" 2>/dev/null && rm -f "$note"
			done
			git merge -q --ff-only '@{u}' || echo "Could not update. Playing the version that is here."
			# This file may be a newer one now.
			exec sh tools/play.sh stay
		fi
	else echo "Could not look for updates. Playing the version that is here."; fi
fi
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
