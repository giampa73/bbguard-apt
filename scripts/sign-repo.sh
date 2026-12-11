#!/bin/bash
# Firma dists/stable/Release nella cartella indicata con la chiave privata del repository.
# La chiave arriva solo dalla variabile d'ambiente APT_SIGNING_KEY (segreto di GitHub Actions)
# e viene accettata solo se la sua impronta è quella scritta nel file FINGERPRINT.
# Uso: APT_SIGNING_KEY="$(cat chiave.asc)" scripts/sign-repo.sh [cartella]
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/.."
OUT=${1:-_site}
FPR=$(tr -d ' \n' < FINGERPRINT)
if [ -z "${APT_SIGNING_KEY:-}" ]; then
    echo "ERRORE: manca il segreto APT_SIGNING_KEY (Settings → Secrets and variables → Actions)" >&2; exit 1
fi
export GNUPGHOME=$(mktemp -d)
trap 'gpgconf --kill all >/dev/null 2>&1 || true; rm -rf "$GNUPGHOME"' EXIT
chmod 700 "$GNUPGHOME"
printf '%s\n' "$APT_SIGNING_KEY" | gpg --batch --quiet --import 2>/dev/null
got=$(gpg --batch --with-colons --list-secret-keys | awk -F: '/^fpr/{print $10; exit}')
if [ "$got" != "$FPR" ]; then
    echo "ERRORE: la chiave del segreto ($got) non è quella del repository ($FPR)" >&2; exit 1
fi
R="$OUT/dists/stable"
rm -f "$R/InRelease" "$R/Release.gpg"
gpg --batch --yes --pinentry-mode loopback --passphrase '' --local-user "$FPR" --digest-algo SHA512 \
    --clearsign --output "$R/InRelease" "$R/Release"
gpg --batch --yes --pinentry-mode loopback --passphrase '' --local-user "$FPR" --digest-algo SHA512 \
    --armor --detach-sign --output "$R/Release.gpg" "$R/Release"
# controllo con la sola chiave pubblica, come farà apt sui PC
gpgv --keyring "$PWD/bbguard-archive-keyring.gpg" "$R/InRelease" 2>&1 | grep -q "Good signature" || {
    echo "ERRORE: InRelease non verificabile con bbguard-archive-keyring.gpg" >&2; exit 1; }
gpgv --keyring "$PWD/bbguard-archive-keyring.gpg" "$R/Release.gpg" "$R/Release" 2>&1 | grep -q "Good signature" || {
    echo "ERRORE: Release.gpg non verificabile" >&2; exit 1; }
echo "Firmato con $FPR"
