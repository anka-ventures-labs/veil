#!/bin/sh
# Prepares the artwork, makes sure that all of it is there, and starts the game:
#   sh tools/play.sh
# The first time takes ten minutes or more, afterwards seconds. It updates itself. "check" after it only
# prepares, and "stay" plays what is here.
cd "$(dirname "$0")/.." || exit 1

# Fetches the newest version first. Git itself refuses to write over anything
# that was changed here by hand. Godot rewrites its own notes (.uid, .import) as
# it goes: where the newest version brings its own, ours make way.
if [ "$1" = stay ] || [ "$1" = check ] || ! git rev-parse -q --verify '@{u}' >/dev/null 2>&1; then :
elif ! git fetch -q 2>/dev/null; then echo "Could not look for updates. Playing the version that is here."
elif git merge-base --is-ancestor '@{u}' HEAD; then echo "This is the newest version."
else
	echo "Updating to the newest version."
	git diff --name-only HEAD '@{u}' | grep -E '\.(uid|import)$|^project\.godot$' | while IFS= read -r note; do
		if git cat-file -e "HEAD:$note" 2>/dev/null; then git checkout -q HEAD -- "$note"
		else rm -f "$note"; fi
	done
	if ! git merge -q --ff-only '@{u}'; then
		echo "Could not update. Playing the version that is here. Changed in this folder:"
		git diff --name-only HEAD | head -5
	fi
	# This file may be a newer one now.
	exec sh tools/play.sh stay "$@"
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
imported=0
for try in 1 2; do
	left=$(missing | grep -c .)
	[ "$left" = 0 ] && [ -f .godot/global_script_class_cache.cfg ] && break
	echo "Preparing artwork, $left files to go. Close Godot's own window meanwhile. This can take ten minutes or more."
	"$godot" --headless --path . --import > .godot/play.log 2>&1
	imported=1
done
# Skip redundant re-import when nothing relevant has changed since the last clean import.
needs_import=0
if [ "$imported" = 0 ]; then
	if [ ! -f .godot/import.stamp ] || [ ! -f .godot/global_script_class_cache.cfg ]; then
		needs_import=1
	elif [ -n "$(find . -maxdepth 4 -not -path './.godot/*' -not -path './.git/*' \( -name '*.import' -o -name '*.gd' -o -name '*.gdshader' -o -name '*.gdshaderinc' -o -name 'project.godot' \) -newer .godot/import.stamp -print -quit 2>/dev/null)" ]; then
		needs_import=1
	fi
fi
if [ "$needs_import" = 1 ]; then
	"$godot" --headless --path . --import > .godot/play.log 2>&1
	imported=1
fi
left=$(missing | grep -c .)
if [ "$left" != 0 ]; then
	echo "$left files could not be prepared:"
	missing | head -5
	echo "The last words of .godot/play.log:"
	tail -15 .godot/play.log
	exit 1
fi
[ "$imported" = 1 ] && touch .godot/import.stamp
echo "All artwork is ready."
[ "${1:-}" = check ] && exit 0
[ "${1:-}" = stay ] && shift
# What follows goes to the game: `sh tools/play.sh place=border` begins there.
if [ "$#" -gt 0 ]; then exec "$godot" --path . -- "$@"; fi
exec "$godot" --path .
