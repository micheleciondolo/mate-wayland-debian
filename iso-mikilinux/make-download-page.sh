#!/bin/sh
# Writes the download page for mikilinux.it: index.html next to the ISO.
# Usage: make-download-page.sh <iso> <out-dir>
set -eu
iso=$1
out=$2
here=$(cd "$(dirname "$0")" && pwd)
name=$(basename "$iso")
size=$(du -m "$iso" | cut -f1)
sum=$(sha256sum "$iso" | cut -d' ' -f1)
date=$(date +%d/%m/%Y)
repo=https://github.com/micheleciondolo/mate-wayland-debian
pages=https://micheleciondolo.github.io/mate-wayland-debian

mkdir -p "$out"
cp "$here/site/logo.png" "$out/logo.png"
cat > "$out/index.html" <<HTML
<!DOCTYPE html>
<html lang="it">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Mikilinux MATE: download</title>
<style>
  body { margin: 0; background: #2f343f; color: #d3dae3; font: 16px/1.6 system-ui, sans-serif; }
  main { max-width: 720px; margin: 0 auto; padding: 48px 24px; }
  header { display: flex; align-items: center; gap: 20px; }
  header img { width: 96px; height: 96px; }
  h1 { margin: 0; font-size: 32px; color: #fff; }
  h2 { margin-top: 40px; font-size: 20px; color: #fff; }
  a { color: #8ac445; }
  .button { display: inline-block; margin: 24px 0 8px; padding: 14px 28px; border-radius: 8px;
            background: #8ac445; color: #1e2228; font-weight: 600; text-decoration: none; }
  code { background: #383c4a; padding: 2px 6px; border-radius: 4px; font-size: 14px; word-break: break-all; }
  .small { font-size: 14px; color: #9aa3b0; }
</style>
</head>
<body>
<main>
<header>
  <img src="logo.png" alt="">
  <div>
    <h1>Mikilinux MATE</h1>
    <div>Debian forky con MATE su Wayland</div>
  </div>
</header>

<p>Una Debian testing con il desktop MATE che gira su Wayland (labwc), tema
Arc-Dark, LibreWolf come browser e l'installer Calamares. Si avvia dalla
chiavetta in modalità live, poi dall'icona "Installa Mikilinux" la si
installa sul disco. Si aggiorna con <code>apt</code> da Debian e dal repository
del progetto. È sperimentale.</p>

<a class="button" href="$name">Scarica l'ISO ($size MB)</a>
<div class="small">$name &middot; $date</div>
<p class="small">SHA-256: <code>$sum</code><br>
Utente della sessione live: <code>mikilinux</code>, password <code>live</code>.</p>

<h2>Come usarla</h2>
<p>Scrivi l'ISO su una chiavetta USB (con <code>dd</code>, GNOME Dischi,
balenaEtcher o Ventoy), avvia il computer dalla chiavetta e scegli
"Installa Mikilinux" sul desktop.</p>

<h2>Codice sorgente</h2>
<p>Mikilinux MATE è fatta di software libero. Il codice sorgente:</p>
<ul>
  <li>sessione MATE Wayland, impostazioni Mikilinux, configurazione di questa ISO:
      <a href="$repo">$repo</a></li>
  <li>pacchetti MATE ricompilati per Wayland: <a href="$pages/sources/">$pages/sources/</a></li>
  <li>tutti gli altri pacchetti vengono da Debian, nelle versioni elencate in
      <a href="$name.packages">$name.packages</a>: i sorgenti sono su
      <a href="https://sources.debian.org/">sources.debian.org</a> e, per ogni versione,
      su <a href="https://snapshot.debian.org/">snapshot.debian.org</a>.</li>
</ul>
<p class="small">Offerta scritta: per tre anni dalla pubblicazione di questa ISO
fornisco, su richiesta, il codice sorgente completo di qualsiasi pacchetto che
contiene, al solo costo della copia. Basta chiederlo aprendo una segnalazione su
<a href="$repo/issues">$repo/issues</a>.</p>

<p class="small">Mikilinux non è un prodotto ufficiale di Debian. Debian è un marchio
registrato di Software in the Public Interest, Inc.</p>
</main>
</body>
</html>
HTML
echo "$out/index.html"
