#!/bin/bash
set -euo pipefail
test "$(git branch --show-current)" = main
test -z "$(git status --porcelain)"
bash tools/build.sh
sha=$(git rev-parse HEAD)
tree=$(for f in Vale.apk version.json; do
    printf '100644 blob %s\t%s\n' "$(git hash-object -w "dist/$f")" "$f"
done | git mktree)
build=$(git commit-tree "$tree" -m "Android $sha")
git push --atomic origin main "$build:refs/tags/apk-$sha"
