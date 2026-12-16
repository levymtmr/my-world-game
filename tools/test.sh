#!/bin/bash
set -eu
export XDG_DATA_HOME=$(mktemp -d)
timeout 100 "$GODOT" "$@" --script tools/test.gd
