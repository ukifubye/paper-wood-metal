#!/bin/bash
# 一次出齐：Web（build/web + zip）→ macOS .app（build/mac + zip）→ 拷到 ~/Desktop/Paperman/
#   bash scripts/release_all.sh
set -e
cd "$(dirname "$0")/.."
OUT="$HOME/Desktop/Paperman"
mkdir -p "$OUT" build/mac build/web

echo "== Web =="
godot --headless --path . --export-release "Web" build/web/index.html 2>&1 | tail -1
(cd build/web && rm -f ../paper-wood-metal-web.zip && zip -q -r -X ../paper-wood-metal-web.zip . -x '*.import' -x '.DS_Store')
cp build/paper-wood-metal-web.zip "$OUT/paper-wood-metal-web.zip"
ls -la build/web/index.pck | awk '{print "web  index.pck:", $5}'

echo "== macOS =="
godot --headless --path . --export-release "macOS" build/mac/PaperWoodMetal.app 2>&1 | tail -1
(cd build/mac && rm -f ../paper-wood-metal-macos.zip && ditto -c -k --sequesterRsrc --keepParent PaperWoodMetal.app ../paper-wood-metal-macos.zip)
cp build/paper-wood-metal-macos.zip "$OUT/paper-wood-metal-macos.zip"
ls -la build/paper-wood-metal-web.zip build/paper-wood-metal-macos.zip "$OUT/paper-wood-metal-macos.zip" | awk '{print $5, $9}'
echo "DONE"
