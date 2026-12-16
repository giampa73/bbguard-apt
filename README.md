# BBguard

**Antivirus gratuito e libero per Linux Mint e Ubuntu, basato su ClamAV**, con protezione in tempo reale,
blocco dei ransomware, dei programmi scaricati sconosciuti e dei siti pericolosi. In italiano.

👉 **Pagina del progetto e installazione: https://giampa73.github.io/bbguard-apt**

Installazione rapida (Linux Mint 21/22, Ubuntu 22.04/24.04):

    wget https://giampa73.github.io/bbguard-apt/bbguard_latest_all.deb
    sudo apt install ./bbguard_latest_all.deb

Poi BBguard si aggiorna da solo con il Gestore aggiornamenti. Licenza GPL-3.0 o successive, senza garanzia.
Problemi: pulsante «Segnala un problema» nella finestra, oppure [Issues](https://github.com/giampa73/bbguard-apt/issues).

---

## Per chi gestisce il repository

Repository APT di **BBguard** (antivirus per Linux Mint basato su ClamAV), pubblicato con GitHub Pages:

    https://giampa73.github.io/bbguard-apt

Il pacchetto `bbguard` (dalla 0.24.0) installa da solo:

- `/usr/share/keyrings/bbguard-archive-keyring.gpg`: chiave pubblica del repository;
- `/etc/apt/sources.list.d/bbguard.list`: `deb [signed-by=/usr/share/keyrings/bbguard-archive-keyring.gpg] https://giampa73.github.io/bbguard-apt stable main`;
- `/etc/apt/preferences.d/bbguard.pref`: da questo indirizzo apt accetta solo il pacchetto `bbguard`.

## Segnalare un problema
Dalla versione 0.29.0 BBguard ha il pulsante **«Segnala un problema»** (in alto nella finestra e nel menu
dell'icona) e il comando `bbguard segnala`: raccoglie diagnostica, versione, sistema e registro del servizio
senza dati personali, li mostra e apre la pagina [Issues](https://github.com/giampa73/bbguard-apt/issues/new)
già compilata. Serve un account GitHub; le segnalazioni sono pubbliche.

## Chiave di firma

Impronta: `71A542C1A3CB8238995D8960F200B058E31E5A42` (ed25519, solo firma).
La parte privata sta **solo** nel segreto `APT_SIGNING_KEY` delle GitHub Actions di questo repository:
non è nel repository, non è nel pacchetto. `scripts/sign-repo.sh` rifiuta qualunque chiave con un'altra impronta.

## Creare la chiave (una volta sola)

`scripts/crea-chiave.sh`, lanciato sul PC di chi gestisce il repository: crea la chiave in memoria (/dev/shm), mostra la parte privata da incollare nel segreto `APT_SIGNING_KEY` e poi la cancella; salva la parte pubblica in `~/bbguard-chiave-pubblica.asc`.

## Pubblicare una nuova versione

1. Copiare `bbguard_<versione>_all.deb` in `pool/main/b/bbguard/` (tenere le ultime 2-3 versioni, togliere le più vecchie).
   La versione più alta diventa anche `bbguard_latest_all.deb` e la «Versione attuale» della pagina (`index.html`).
2. Commit e push su `main`.
3. L'azione «Pubblica il repository APT» costruisce gli indici (`scripts/build-repo.sh`), li firma
   (`scripts/sign-repo.sh`) e li mette sul ramo `gh-pages`. Nel pool sono ammessi solo pacchetti `bbguard` per `all`.

Entro qualche ora il Gestore aggiornamenti di Mint propone la nuova versione.

## Prova in locale (senza la chiave vera)

    scripts/build-repo.sh /tmp/site
