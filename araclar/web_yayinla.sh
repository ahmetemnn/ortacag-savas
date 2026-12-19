#!/bin/bash
# Web sürümünü derler ve ortacag-savas-oyna reposuna gönderir.
# Tarayıcı önbelleği eski paketi tutmasın diye index.pck adresine sürüm eklenir.
set -e
cd "$(dirname "$0")/.."
python3 araclar/filtre_guncelle.py
rm -rf build/web && mkdir -p build/web
godot --headless --export-release "Web" build/web/index.html >/dev/null 2>&1
SURUM=$(git rev-parse --short HEAD)-$(date +%s)
python3 - "$SURUM" <<'PY'
import sys, re
p = "build/web/index.html"; s = open(p).read()
s, n = re.subn(r'"executable":"index"', '"executable":"index","mainPack":"index.pck?v=%s"' % sys.argv[1], s)
assert n == 1
s = s.replace('src="index.js"', 'src="index.js?v=%s"' % sys.argv[1])
open(p, "w").write(s)
PY
HEDEF=../ortacag-savas-oyna
cp build/web/* $HEDEF/
cd $HEDEF && git add -A && git commit -qm "${1:-Web güncellemesi}" && git push -q origin main
echo "yayınlandı: $SURUM"
