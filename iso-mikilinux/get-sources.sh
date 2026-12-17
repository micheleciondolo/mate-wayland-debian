#!/bin/sh
# Downloads the Debian source packages of everything installed in a live
# image's root. Usage: get-sources.sh <image-root> <out-dir>
set -eu
root=$1
out=$2
rm -rf "$out"
mkdir -p "$out"
apt_dir=$(mktemp -d)
mkdir -p "$apt_dir/lists/partial" "$apt_dir/archives/partial"

cat > "$apt_dir/sources.list" <<LIST
deb-src http://deb.debian.org/debian forky main contrib non-free non-free-firmware
deb-src http://deb.debian.org/debian-security forky-security main contrib non-free non-free-firmware
LIST
apt_opts="-o Dir::Etc::SourceList=$apt_dir/sources.list -o Dir::Etc::SourceParts=/dev/null
          -o Dir::State::Lists=$apt_dir/lists -o Dir::Cache::Archives=$apt_dir/archives
          -o APT::Get::Only-Source=true -o Acquire::Retries=5"
# shellcheck disable=SC2086
apt-get $apt_opts update

# source name and version of every installed package (the version of the
# source can differ from the binary's, e.g. after a binNMU).
[ -d "$root/var/lib/dpkg" ] || { echo "No installed system in $root" >&2; exit 1; }
chroot "$root" dpkg-query -W -f='${db:Status-Abbrev} ${source:Package} ${source:Version}\n' |
    awk '$1 == "ii" { print $2, $3 }' | sort -u > "$out/source-packages.txt"
echo "$(wc -l < "$out/source-packages.txt") source packages"

missing="$out/NOT-FROM-DEBIAN.txt"
{
    echo "Source packages of this image that are not in Debian's archive."
    echo "The MATE Wayland packages: https://micheleciondolo.github.io/mate-wayland-debian/sources/"
    echo "The session and mikilinux-settings: https://github.com/micheleciondolo/mate-wayland-debian"
    echo "LibreWolf: https://codeberg.org/librewolf"
    echo
} > "$missing"

# Several downloads at a time. A package whose source cannot be found is
# noted in NOT-FROM-DEBIAN.txt instead of stopping the build.
export apt_opts out
xargs -P 6 -L 1 sh -c '
    name=$1; version=$2; dir="$out/$name"
    mkdir -p "$dir"
    if (cd "$dir" && apt-get $apt_opts source --download-only "$name=$version" >/dev/null 2>&1); then
        :
    else
        rm -rf "$dir"
        echo "$name $version" >> "$out/.missing"
    fi
' sh < "$out/source-packages.txt"
[ -f "$out/.missing" ] && sort "$out/.missing" >> "$missing" && rm -f "$out/.missing"

# A page listing everything (web servers often show no folder listings).
{
    echo '<!DOCTYPE html><html><head><meta charset="utf-8"><title>Mikilinux MATE: sources</title></head><body>'
    echo '<h1>Source code of the packages in Mikilinux MATE</h1>'
    echo '<p><a href="NOT-FROM-DEBIAN.txt">Packages not from Debian, and where their source is</a> &middot;'
    echo '<a href="source-packages.txt">all source packages and versions</a></p><ul>'
    (cd "$out" && find . -mindepth 2 -type f | sed 's#^\./##' | sort) | while read -r f; do
        echo "<li><a href=\"$f\">$f</a></li>"
    done
    echo '</ul></body></html>'
} > "$out/index.html"
rm -rf "$apt_dir"
echo "Sources: $(du -sh "$out" | cut -f1) in $(find "$out" -mindepth 2 -type f | wc -l) files; not from Debian: $(($(wc -l < "$missing") - 5))"
