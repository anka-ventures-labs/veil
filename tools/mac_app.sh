#!/bin/bash
# Makes the game as an app for this Apple silicon Mac and installs it.
#   tools/mac_app.sh [folder, ~/Applications if not given]
# Godot will not export for Apple silicon without a second copy of every texture
# in ASTC. Every such Mac reads BPTC, so the pack goes into Godot's own player by
# hand. Signed for this Mac only: to give it to others, sign and notarize it.
# Needs Godot's export templates (Editor > Manage Export Templates).
set -eu
cd "$(dirname "$0")/.."
into="${1:-$HOME/Applications}"
name="Veil of the Mandate"
player="$HOME/Library/Application Support/Godot/export_templates/4.7.2.stable/macos.zip"
version="$(sed -n 's/^application\/short_version="\(.*\)"/\1/p' export_presets.cfg | head -1)"
[ -f "$player" ] || { echo "No export templates at $player"; exit 1; }

work="$(mktemp -d "${TMPDIR:-/tmp}/veil-app.XXXXXX")"
trap 'python3 -c "import shutil, sys; shutil.rmtree(sys.argv[1], True)" "$work"' EXIT
app="$work/$name.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources" "$work/icon.iconset" "$into"

tools/godot.sh --headless --export-pack macOS "$app/Resources/Veil.pck" > "$work/log" 2>&1 || { tail -20 "$work/log"; exit 1; }
unzip -p "$player" macos_template.app/Contents/MacOS/godot_macos_release.universal > "$work/player"
lipo "$work/player" -thin arm64 -output "$app/MacOS/Veil"
chmod +x "$app/MacOS/Veil"
oldest="$(otool -l "$app/MacOS/Veil" | awk '/minos/ { print $2; exit }')"

for size in 16 32 128 256 512; do
	sips -s format png -z $size $size seal.svg --out "$work/icon.iconset/icon_${size}x$size.png" > /dev/null
	sips -s format png -z $((size * 2)) $((size * 2)) seal.svg --out "$work/icon.iconset/icon_${size}x$size@2x.png" > /dev/null
done
iconutil -c icns "$work/icon.iconset" -o "$app/Resources/icon.icns"

cat > "$app/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleExecutable</key><string>Veil</string>
<key>CFBundleName</key><string>$name</string>
<key>CFBundleDisplayName</key><string>$name</string>
<key>CFBundleIconFile</key><string>icon.icns</string>
<key>CFBundleIdentifier</key><string>games.lingzhou.veil</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>$version</string>
<key>CFBundleVersion</key><string>$version</string>
<key>LSMinimumSystemVersion</key><string>$oldest</string>
<key>LSApplicationCategoryType</key><string>public.app-category.action-games</string>
<key>NSPrincipalClass</key><string>NSApplication</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
P
plutil -lint -s "$app/Info.plist"
codesign --force --sign - "$work/$name.app"
codesign --verify --strict "$work/$name.app"

# The new one stands ready before the old one goes.
if [ -e "$into/$name.app" ]; then mv "$into/$name.app" "$work/before.app"; fi
mv "$work/$name.app" "$into/"
echo "$into/$name.app"
