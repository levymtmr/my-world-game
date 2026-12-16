#!/bin/bash
set -euo pipefail
if test -f .local/env; then source .local/env; fi
mkdir -p dist/dex dist/classes
touch dist/.gdignore
bash tools/test.sh --headless 2>&1 | tee dist/test.log
grep -q '^PASS' dist/test.log
if grep -q "SCRIPT ERROR:" dist/test.log; then exit 1; fi
"$GODOT" --headless --export-release Android "$PWD/dist/base.apk" > dist/log 2>&1 || { tail -30 dist/log; exit 1; }
platform=$ANDROID_HOME/platforms/android-35/android.jar
javac --release 11 -cp "$platform" -d dist/classes tools/Updater.java
d8 --min-api 24 --lib "$platform" --output dist/dex dist/classes/com/levymtmr/valeambar/Updater.class
python3 tools/package.py
zipalign -f -P 16 4 dist/package.apk dist/aligned.apk
apksigner sign --ks .local/vale.jks --ks-key-alias vale --ks-pass file:.local/pass --out dist/Vale.apk dist/aligned.apk
apksigner verify --verbose --print-certs dist/Vale.apk
aapt dump xmltree dist/Vale.apk AndroidManifest.xml >dist/manifest
grep -A3 'androidx.core.content.FileProvider' dist/manifest | grep 'valeambar.fileprovider'
aapt dump badging dist/Vale.apk > dist/badging
head -1 dist/badging
grep 'native-code' dist/badging
code=$(sed -n 's/^version\/code=//p' export_presets.cfg)
python3 - "$code" <<'PY'
from pathlib import Path
import hashlib,sys,json,re
version=re.search(r'^version/name="([^"]+)"',Path('export_presets.cfg').read_text(),re.M)[1]
notes=Path('RELEASE.md').read_text().strip()
manifest=json.dumps(dict(code=int(sys.argv[1]),sha256=hashlib.sha256(Path('dist/Vale.apk').read_bytes()).hexdigest(),version=version,notes=notes),ensure_ascii=False)
if len(manifest.encode())>4096: raise ValueError("Reduza RELEASE.md para compatibilidade com o atualizador")
Path('dist/version.json').write_text(manifest)
PY
