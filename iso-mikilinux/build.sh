#!/bin/sh
# Builds the Mikilinux MATE live/install ISO with live-build.
#
# Run as root on Debian forky (the GitHub workflow uses a debian:forky
# container). Downloads Debian from deb.debian.org and the MATE Wayland
# packages from this repository's APT site ($REPO_URL), so the ISO gets
# what is published there, not local builds.
#
# Output: iso-mikilinux/out/mikilinux-mate-<date>-amd64.iso
set -eu

here=$(cd "$(dirname "$0")" && pwd)
top=$(dirname "$here")
url=${REPO_URL:-https://micheleciondolo.github.io/mate-wayland-debian}
work=${WORK:-$here/work}
out=$here/out

apt-get update
apt-get install -y --no-install-recommends live-build debootstrap curl ca-certificates \
    debian-archive-keyring xorriso squashfs-tools mtools dosfstools \
    grub-efi-amd64-bin grub-pc-bin syslinux syslinux-common isolinux

rm -rf "$work"
mkdir -p "$work" "$out"
cp -r "$here/auto" "$here/config" "$work/"
cd "$work"

# This repository: its signing key, and every package it publishes (so all
# of Debian's MATE packages that it rebuilds are replaced).
curl -fsSL --retry 6 --retry-delay 10 --retry-all-errors "$url/mate-wayland-debian.asc" -o config/archives/mate-wayland-debian.key.chroot
cp config/archives/mate-wayland-debian.key.chroot config/archives/mate-wayland-debian.key.binary
{
    echo "# Every package of $url (packages.txt)."
    curl -fsSL --retry 6 --retry-delay 10 --retry-all-errors "$url/packages.txt"
} > config/package-lists/repository.list.chroot

# Boot menu: live-build's own, with Mikilinux's picture and names, starting
# by itself after five seconds.
cp -r /usr/share/live/build/bootloaders config/bootloaders
cp "$here/boot-splash.svg" config/bootloaders/splash.svg
sed -i 's/^timeout 0$/timeout 50/' config/bootloaders/isolinux/isolinux.cfg
grep -q '^timeout 50$' config/bootloaders/isolinux/isolinux.cfg
echo 'set timeout=5' >> config/bootloaders/grub-pc/config.cfg
sed -i 's/Live system/Mikilinux MATE/' config/bootloaders/syslinux_common/live.cfg.in \
    config/bootloaders/grub-pc/grub.cfg

# Installer, its branding and the live session's own files.
inc=config/includes.chroot
mkdir -p "$inc/etc/calamares" "$inc/usr/bin" "$inc/usr/share/applications" \
    "$inc/etc/skel/Desktop" "$inc/etc/skel/Scrivania" "$inc/etc/lightdm/lightdm.conf.d"
cp -r "$here/calamares/." "$inc/etc/calamares/"
install -m755 "$here/live/mikilinux-install" "$inc/usr/bin/mikilinux-install"
install -m644 "$here/live/mikilinux-install.desktop" "$inc/usr/share/applications/mikilinux-install.desktop"
install -m755 "$here/live/mikilinux-install.desktop" "$inc/etc/skel/Desktop/mikilinux-install.desktop"
install -m755 "$here/live/mikilinux-install.desktop" "$inc/etc/skel/Scrivania/mikilinux-install.desktop"
install -m644 "$here/live/90-mikilinux-live.conf" "$inc/etc/lightdm/lightdm.conf.d/90-mikilinux-live.conf"

lb clean --purge >/dev/null 2>&1 || true
lb config
lb build

iso=$(ls -1 ./*.iso 2>/dev/null | head -1)
[ -n "$iso" ] || { echo "live-build made no ISO." >&2; exit 1; }
name="mikilinux-mate-$(date +%Y%m%d)-amd64.iso"
mv "$iso" "$out/$name"
# The exact list of packages (and versions) in the image.
pkgs=$(ls -1 ./*.packages 2>/dev/null | head -1)
[ -n "$pkgs" ] && cp "$pkgs" "$out/${name%.iso}.packages"
(cd "$out" && sha256sum "$name" > "$name.sha256")
ls -l "$out"

# The source of every package in the image: the exact source packages and
# versions installed in it, downloaded from Debian (Debian keeps every
# version on snapshot.debian.org too). Packages that do not come from Debian
# (this repository's, LibreWolf) are listed in NOT-FROM-DEBIAN.txt with where
# their source is. One folder per source package, so a later upload only
# sends what changed.
"$here/get-sources.sh" "$work/chroot" "$here/out-source"
