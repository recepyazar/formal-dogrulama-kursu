#!/usr/bin/env bash
# YosysHQ OSS CAD Suite'in en son sürümünü (Linux x86-64) yönetici yetkisi olmadan kurar.
# Kullanım: bash tools/install_oss_cad_suite.sh [kurulum-klasörü]   (varsayılan: ~/tools)
set -euo pipefail

DEST="${1:-$HOME/tools}"
API="https://api.github.com/repos/YosysHQ/oss-cad-suite-build/releases/latest"

if [ -x "$DEST/oss-cad-suite/bin/sby" ]; then
    echo "OSS CAD Suite zaten kurulu: $DEST/oss-cad-suite"
    echo "Araçları yüklemek için: source $DEST/oss-cad-suite/environment"
    exit 0
fi

echo "En son sürüm aranıyor..."
URL="$(curl -fsSL "$API" | python3 -c '
import json, sys
assets = json.load(sys.stdin)["assets"]
print(next(a["browser_download_url"] for a in assets
           if a["name"].startswith("oss-cad-suite-linux-x64") and a["name"].endswith(".tgz")))
')"

mkdir -p "$DEST"
TMP="$(mktemp "$DEST/oss-cad-suite.XXXXXX.tgz")"
trap 'rm -f "$TMP"' EXIT
echo "İndiriliyor: $URL (yaklaşık 750 MB)..."
curl -fL --progress-bar -o "$TMP" "$URL"
echo "$DEST içine açılıyor..."
tar xzf "$TMP" -C "$DEST"

echo
echo "Tamam. Her yeni terminalde araçları şununla yükle:"
echo "    source $DEST/oss-cad-suite/environment"
