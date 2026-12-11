#!/bin/bash
# Crea sul tuo PC la chiave che firma il repository APT di BBguard.
#  - la parte PRIVATA viene mostrata in una finestra per copiarla nel segreto APT_SIGNING_KEY
#    di GitHub, poi viene cancellata: resta solo su GitHub;
#  - la parte PUBBLICA viene salvata in ~/bbguard-chiave-pubblica.asc (si può dare a chiunque).
# Uso: bash crea-chiave.sh   (come utente normale, non con sudo)
set -euo pipefail
export LC_ALL=C
if [ "$(id -u)" = 0 ]; then echo "Lancialo senza sudo." >&2; exit 1; fi

DIR=$(mktemp -d /dev/shm/bbguard-chiave.XXXXXX)      # in memoria, mai sul disco
chmod 700 "$DIR"
export GNUPGHOME="$DIR/gnupg"
mkdir -m 700 "$GNUPGHOME"
cleanup() {
    gpgconf --kill all >/dev/null 2>&1 || true
    [ -f "$DIR/chiave-privata.txt" ] && shred -u "$DIR/chiave-privata.txt" 2>/dev/null || true
    rm -rf "$DIR"
}
trap cleanup EXIT

gpg --batch --quiet --pinentry-mode loopback --passphrase '' \
    --quick-gen-key "BBguard - firma del repository APT" ed25519 sign never 2>/dev/null
FPR=$(gpg --batch --with-colons --list-secret-keys | awk -F: '/^fpr/{print $10; exit}')
gpg --batch --armor --export-secret-keys "$FPR" > "$DIR/chiave-privata.txt"
PUB="$HOME/bbguard-chiave-pubblica.asc"
gpg --batch --armor --export "$FPR" > "$PUB"

cat <<EOF

Chiave creata. Impronta: $FPR

1. Si apre una finestra con la chiave PRIVATA.
   Premi Ctrl+A e poi Ctrl+C per copiarla tutta, poi chiudi la finestra SENZA salvare.
2. Su GitHub: repository bbguard-apt → Settings → Secrets and variables → Actions
   → New repository secret.  Name: APT_SIGNING_KEY   Secret: incolla (Ctrl+V) → Add secret.
3. Torna qui e premi Invio: la chiave privata viene cancellata dal PC.

La chiave PUBBLICA è in: $PUB  (mandala a Claude nella chat del progetto).
EOF
if command -v xed >/dev/null; then xed --new-window "$DIR/chiave-privata.txt" >/dev/null 2>&1 &
else xdg-open "$DIR/chiave-privata.txt" >/dev/null 2>&1 & fi
read -r -p "Premi Invio quando il segreto è salvato su GitHub... " _
echo "Fatto: chiave privata cancellata. Chiave pubblica: $PUB"
