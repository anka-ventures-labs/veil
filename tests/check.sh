#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
test_root="$(mktemp -d "$PWD/.godot/veil-test.XXXXXX")"
XDG_DATA_HOME="$test_root" godot --headless --script res://tests/play.gd
