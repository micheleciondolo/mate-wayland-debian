#!/bin/sh
# Checks that the APT repository made by make-apt-repo.sh installs on a clean
# Debian system: bootstraps Debian $SUITE in iso/cache/testroot, installs the
# MATE desktop from Debian, adds the repository (from a local directory) with
# the same pin setup.sh uses, and installs what setup.sh installs. Fails if
# apt cannot resolve the dependencies or if any of Debian's MATE packages is
# not replaced.
#
# Usage: sudo env DISTRO=debian SUITE=forky packaging/test-install.sh <repo dir>
set -eu

here=$(cd "$(dirname "$0")" && pwd)
top=$(dirname "$here")
repo=$(cd "$1" && pwd)
DISTRO=debian
suite=${SUITE:-forky}
mirror=${MIRROR:-http://deb.debian.org/debian}
cache="$top/iso/cache"
root="$cache/testroot"
. "$top/lib/ubuntu-root.sh"
isolate "$0" "$@"

trap 'unmount_under "$root"' EXIT
find_keyring
safe_rm "$root"
mkdir -p "$root"
bootstrap "$root"
mount_system "$root"
mkdir -p "$root/repo"
mount --bind "$repo" "$root/repo"

in_root "$root" apt-get update
# What a user of the Debian MATE live image already has: the full MATE
# desktop, whose packages the repository must all replace.
in_root "$root" apt-get -y install mate-desktop-environment lightdm
echo "== Debian's MATE:"
in_root "$root" dpkg-query -W mate-panel caja

cat > "$root/etc/apt/sources.list.d/mate-wayland-debian.sources" <<EOF
Types: deb
URIs: file:/repo
Suites: $suite
Components: main
Trusted: yes
EOF
cat > "$root/etc/apt/preferences.d/mate-wayland-debian" <<EOF
Package: *
Pin: release o=mate-wayland-debian
Pin-Priority: 1001
EOF
in_root "$root" apt-get update
# The same packages setup.sh installs.
packages=$(cat "$repo/packages.txt")
in_root "$root" apt-get -y install --install-recommends $packages \
    xdg-desktop-portal-wlr xdg-desktop-portal-gtk network-manager-applet \
    pavucontrol gammastep

echo "== After installing the repository's packages:"
in_root "$root" dpkg-query -W labwc $packages
# Every package of the repository must now be ours: one left at Debian's
# version (as mate-control-center once was) keeps the X11 behaviour.
for p in $packages; do
    in_root "$root" dpkg-query -W -f='${Version}\n' "$p" | grep -q -e mwd -e '+git' ||
        die "$p is still Debian's, not the Wayland build."
done
[ -f "$root/usr/share/wayland-sessions/mate-wayland-desktop.desktop" ] ||
    die "The session entry is missing."
echo "Install test passed."
