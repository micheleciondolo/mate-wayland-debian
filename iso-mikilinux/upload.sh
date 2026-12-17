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
    lftp -c "set ftp:ssl-allow true; set ftp:ssl-force true; set ftp:ssl-protect-data true;
             set ssl:verify-certificate ${FTP_VERIFY_CERT:-yes}; set net:max-retries 3;
             set net:reconnect-interval-base 10;
             open --env-password -u \"$FTP_USER\" \"$FTP_HOST\"; $1"
}

ftp "mkdir -p -f \"$dir\"; cd \"$dir\";
     put -c \"$iso\" -o \"$name\";
     put \"$iso.sha256\" -o \"$name.sha256\";
     put \"${iso%.iso}.packages\" -o \"$name.packages\";
     put \"$page/logo.png\" -o logo.png;
     put \"$page/index.html\" -o index.html"

# Older ISOs: all but the two newest go (their checksum and list with them).
old=$(ftp "cd \"$dir\"; cls -1 mikilinux-mate-*-amd64.iso" | sort -r | tail -n +3)
for f in $old; do
    ftp "cd \"$dir\"; rm -f \"$f\" \"$f.sha256\" \"$f.packages\""
    echo "removed $f"
done
echo "Published: $dir/$name"
