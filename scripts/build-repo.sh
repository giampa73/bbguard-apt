#!/bin/bash
# Costruisce il repository APT (senza firma) nella cartella indicata (predefinita: _site).
# Uso: scripts/build-repo.sh [cartella]
# Accetta solo pacchetti «bbguard» per architettura «all»: qualunque altro file nel pool
# ferma la pubblicazione, così un errore non può mai distribuire altri programmi.
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
OUT=${1:-_site}
ARCHES="amd64 arm64 i386"

shopt -s nullglob
debs=(pool/main/b/bbguard/*.deb)
if [ ${#debs[@]} -eq 0 ]; then
    echo "ERRORE: nessun pacchetto in pool/main/b/bbguard/" >&2; exit 1
fi
others=$(find pool -type f ! -path 'pool/main/b/bbguard/bbguard_*_all.deb' | head -5)
if [ -n "$others" ]; then
    echo "ERRORE: nel pool ci sono file non ammessi:" >&2; echo "$others" >&2; exit 1
fi
for f in "${debs[@]}"; do
    pkg=$(dpkg-deb -f "$f" Package); arch=$(dpkg-deb -f "$f" Architecture); ver=$(dpkg-deb -f "$f" Version)
    if [ "$pkg" != "bbguard" ] || [ "$arch" != "all" ] || [ "$(basename "$f")" != "bbguard_${ver}_all.deb" ]; then
        echo "ERRORE: $f non è un pacchetto bbguard valido ($pkg $ver $arch)" >&2; exit 1
    fi
done

rm -rf "$OUT"; mkdir -p "$OUT"
cp -r pool "$OUT/pool"
cp bbguard-archive-keyring.gpg bbguard-archive-keyring.asc FINGERPRINT index.html mascotte-128.png "$OUT/"
touch "$OUT/.nojekyll"
latest=$(printf '%s\n' "${debs[@]}" | sort -V | tail -1)
latest_ver=$(dpkg-deb -f "$latest" Version)
cp "$latest" "$OUT/bbguard_latest_all.deb"          # link fisso per la prima installazione
links=$(for f in $(printf '%s\n' "${debs[@]}" | sort -rV); do
    printf '<li><a href="%s">%s</a></li>\n' "$f" "$(basename "$f")"; done)
python3 - "$OUT/index.html" "$links" "$latest_ver" <<'PY'
import sys
p, links, ver = sys.argv[1:4]
s = open(p, encoding="utf-8").read()
s = s.replace("<!--PACCHETTI-->", links).replace("<!--VERSIONE-->", ver)
open(p, "w", encoding="utf-8").write(s)
PY
cd "$OUT"
for arch in $ARCHES; do
    d=dists/stable/main/binary-$arch
    mkdir -p "$d"
    apt-ftparchive --arch "$arch" packages pool > "$d/Packages"
    gzip -9nk "$d/Packages"
    xz -k "$d/Packages"
done
apt-ftparchive \
    -o APT::FTPArchive::Release::Origin=BBguard \
    -o APT::FTPArchive::Release::Label=BBguard \
    -o APT::FTPArchive::Release::Suite=stable \
    -o APT::FTPArchive::Release::Codename=stable \
    -o "APT::FTPArchive::Release::Architectures=$ARCHES" \
    -o APT::FTPArchive::Release::Components=main \
    -o "APT::FTPArchive::Release::Description=BBguard, antivirus per Linux" \
    release dists/stable > Release.tmp
mv Release.tmp dists/stable/Release
echo "Repository costruito in $OUT con ${#debs[@]} pacchetti:"
grep -h '^Version:' dists/stable/main/binary-amd64/Packages | sed 's/^/  /'
