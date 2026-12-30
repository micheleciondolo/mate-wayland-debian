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

# Aruba's FTP server with TLS 1.3 lost the end of uploads (files stopped
# at 16 KiB), so TLS 1.2 is used, and every upload is checked by its size.
ftp() {
    lftp -c "set cmd:fail-exit yes; set ssl:priority NORMAL:-VERS-TLS1.3; set ftp:ssl-allow true; set ftp:ssl-force true; set ftp:ssl-protect-data true;
             set ssl:verify-certificate ${FTP_VERIFY_CERT:-yes}; set net:max-retries 3;
             set net:reconnect-interval-base 10;
             open --env-password -u \"$FTP_USER\" \"$FTP_HOST\"; $1"
}

# Uploads one file and checks that the server has all of it; resumes up to
# five times. Usage: put_checked <local file> <remote name> (in $dir).
put_checked() {
    want=$(stat -c %s "$1")
    for try in 1 2 3 4 5; do
        ftp "mkdir -p -f \"$dir\"; cd \"$dir\"; put -c \"$1\" -o \"$2\"" || true
        have=$(ftp "cd \"$dir\"; cls --size --block-size=1 \"$2\"" 2>/dev/null | awk '{ print $1; exit }') || have=0
        [ "${have:-0}" = "$want" ] && return 0
        echo "$2: ${have:-0} of $want bytes, again ($try)"
        [ "${have:-0}" -gt "$want" ] 2>/dev/null && ftp "cd \"$dir\"; rm -f \"$2\"" || true
        sleep 10
    done
    echo "$2 did not reach the server whole." >&2
    return 1
}

# PAGE_ONLY=true: the ISO is there already, only the page has changed.
if [ "${PAGE_ONLY:-}" = true ]; then
    ftp "cd \"$dir\"; cls -1 \"$name\"" >/dev/null
    ftp "cd \"$dir\"; rm -f index.html"
    put_checked "$page/index.html" index.html
    echo "Page published: $dir/index.html"
    exit 0
fi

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
ftp "cd \"$dir\"; rm -f \"$name\"; mv \"$name.part\" \"$name\""
# The small files: removed first, so an old cut-off copy is not resumed.
ftp "cd \"$dir\"; rm -f \"$name.sha256\" \"$name.packages\" logo.png index.html"
put_checked "$iso.sha256" "$name.sha256"
put_checked "${iso%.iso}.packages" "$name.packages"
put_checked "$page/logo.png" logo.png
put_checked "$page/index.html" index.html

# The source of every package in the image, when this run built it (it is
# not kept in the workflow's artifact). Only new or changed files are sent;
# nothing is deleted, so the sources of the previous ISO stay too.
srcdir="$here/out-source"
if [ -d "$srcdir" ] && [ -n "$(ls -A "$srcdir")" ]; then
    # Files of another size than the local ones (new, changed, or cut off by
    # an earlier upload) are sent again; a second pass catches any that a
    # dropped connection left short this time.
    for pass in 1 2; do
        ftp "mkdir -p -f \"$dir/sources\"; cd \"$dir/sources\";
             mirror -R --ignore-time --parallel=4 --no-perms \"$srcdir\" ."
    done
    echo "Sources uploaded"
fi

# Older ISOs: all but the two newest go (their checksum and list with them).
old=$(ftp "cd \"$dir\"; cls -1 mikilinux-mate-*-amd64.iso" 2>/dev/null | sort -r | tail -n +3) || old=""
for f in $old; do
    ftp "cd \"$dir\"; rm -f \"$f\" \"$f.sha256\" \"$f.packages\""
    echo "removed $f"
done
echo "Published: $dir/$name"
