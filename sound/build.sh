#!/bin/bash
# Recordings -> sound/town.bin and sound/town.json. Run from the repo root:
#   sound/build.sh STORE [RAW]
# STORE keeps the decoded recordings between runs. It needs ffmpeg and numpy.
set -e
[ $# -ge 1 ] || { sed -n 2,4p "$0"; exit 1; }
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root"
python3 -I sound/fetch.py "$@"
# tools/godot.sh reads GODOT itself, so the bank tool gets a wrapper.
godot=$(mktemp)
trap 'rm -f "$godot"' EXIT
printf '#!/bin/bash\nexec env -u GODOT "%s/tools/godot.sh" "$@"\n' "$root" > "$godot"
chmod +x "$godot"
GODOT="$godot" ${PYTHON:-python3} -I tools/sound_bank.py sound/recipe.json "$1" sound
ls -l sound/town.bin sound/town.json
