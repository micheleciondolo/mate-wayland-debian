#!/bin/sh
# Uploads the ISO and its download page to the website over FTP (with TLS),
# then keeps only the two newest ISOs there.
# Environment: FTP_HOST, FTP_USER, FTP_PASSWORD, FTP_DIR (folder on the
# server), FTP_VERIFY_CERT (yes|no, default yes).
# Usage: upload.sh <iso>
set -eu
iso=$1
here=$(cd "$(dirname "$0")" && pwd)
page=$(mktemp -d)
"$here/make-download-page.sh" "$iso" "$page" >/dev/null
name=$(basename "$iso")
dir=${FTP_DIR:-/www.mikilinux.it/mate}
export LFTP_PASSWORD="$FTP_PASSWORD"

ftp() {
    lftp -c "set cmd:fail-exit yes; set ftp:ssl-allow true; set ftp:ssl-force true; set ftp:ssl-protect-data true;
             set ssl:verify-certificate ${FTP_VERIFY_CERT:-yes}; set net:max-retries 3;
             set net:reconnect-interval-base 10;
             open --env-password -u \"$FTP_USER\" \"$FTP_HOST\"; $1"
}

# The ISO goes up under a temporary name (.part), resumed if a connection
# drops, until the server has exactly as many bytes as the ISO; only then
# does it replace a same-named ISO (a second build on the same day).
# Anything that fails stops the upload with an error (cmd:fail-exit).
size=$(stat -c %s "$iso")
got=0
for attempt in 1 2 3 4 5; do
    ftp "mkdir -p -f \"$dir\"; cd \"$dir\"; put -c \"$iso\" -o \"$name.part\"" || true
    got=$(ftp "cd \"$dir\"; cls --size --block-size=1 \"$name.part\"" 2>/dev/null | awk '{ print $1; exit }') || got=0
    echo "attempt $attempt: ${got:-0} of $size bytes on the server"
    [ "${got:-0}" = "$size" ] && break
    sleep 30
done
if [ "${got:-0}" != "$size" ]; then
    echo "The ISO did not reach the server whole." >&2
    exit 1
fi
ftp "cd \"$dir\"; rm -f \"$name\"; mv \"$name.part\" \"$name\";
     put \"$iso.sha256\" -o \"$name.sha256\";
     put \"${iso%.iso}.packages\" -o \"$name.packages\";
     put \"$page/logo.png\" -o logo.png;
     put \"$page/index.html\" -o index.html"

# The source of every package in the image, when this run built it (it is
# not kept in the workflow's artifact). Only new or changed files are sent;
# nothing is deleted, so the sources of the previous ISO stay too.
srcdir="$here/out-source"
if [ -d "$srcdir" ] && [ -n "$(ls -A "$srcdir")" ]; then
    ftp "mkdir -p -f \"$dir/sources\"; cd \"$dir/sources\";
         mirror -R --only-newer --parallel=4 --no-perms \"$srcdir\" ."
    echo "Sources uploaded"
fi

# Older ISOs: all but the two newest go (their checksum and list with them).
old=$(ftp "cd \"$dir\"; cls -1 mikilinux-mate-*-amd64.iso" 2>/dev/null | sort -r | tail -n +3) || old=""
for f in $old; do
    ftp "cd \"$dir\"; rm -f \"$f\" \"$f.sha256\" \"$f.packages\""
    echo "removed $f"
done
echo "Published: $dir/$name"
