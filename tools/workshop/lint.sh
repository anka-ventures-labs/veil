#!/bin/sh
# Parse errors in every script. Nothing printed is good. Also makes the .uid files of new scripts.
#   sh tools/workshop/lint.sh
cd "$(dirname "$0")/../.." || exit 1
# Serialize with the game's tests and exports; propagate parse failures.
log=$(mktemp "${TMPDIR:-/tmp}/veil-lint.XXXXXX") || exit 1
trap 'rm -f "$log"' EXIT
check() {
	bash tools/godot.sh --headless "$@" > "$log" 2>&1 || { tail -30 "$log"; return 1; }
	if grep -A1 -E 'Parse Error|SCRIPT ERROR' "$log"; then return 1; fi
}
check --import || exit 1
git ls-files -co --exclude-standard '*.gd' | sort -u | grep -E '^(game|ui|people|animals|places|world|tests|tools)/' |
while IFS= read -r script; do
	[ -f "$script" ] || continue
	check --check-only --script "res://$script" || exit 1
done
