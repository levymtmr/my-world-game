#!/bin/bash
set -eu
export XDG_DATA_HOME=$(mktemp -d)
timeout 60 "$GODOT" "$@" --script tools/test.gd
