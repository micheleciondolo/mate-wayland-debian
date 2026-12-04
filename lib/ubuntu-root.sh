# Shared by iso/build-iso.sh and packaging/build-all.sh (sourced, not run).
#
# Everything that needs Ubuntu (building packages, installing the system
# for the ISO, packing the image) happens inside Ubuntu system directories
# under iso/cache/ and iso/work/, so the build host can be any Linux with
# debootstrap. The host is protected as follows:
#   - Nothing is installed on the host.
#   - The build runs in private mount, process, hostname and IPC
#     namespaces. Its mounts are invisible to the host and vanish when it
#     ends; package scripts cannot see or signal host processes.
#   - The host's /dev and /sys are never made available inside, so no
#     package script can reach the host's disks or EFI variables.
#   - Nothing is deleted while anything is still mounted beneath it.
#
# Callers set: suite, mirror, cache.
#
# DISTRO selects the distribution the build systems are made of:
#   DISTRO=ubuntu (default)  Ubuntu, as upstream
#   DISTRO=debian            Debian (e.g. SUITE=forky MIRROR=http://deb.debian.org/debian)
distro=${DISTRO:-ubuntu}
case "$distro" in
    ubuntu|debian) ;;
    *) echo "Unknown DISTRO: $distro (ubuntu or debian)" >&2; exit 1 ;;
esac

die() { echo "$*" >&2; exit 1; }

# Re-run the calling script inside private namespaces: isolate "$0" "$@"
isolate() {
    [ "$(id -u)" -eq 0 ] || die "Run with sudo."
    for tool in debootstrap unshare chroot findmnt sha256sum; do
        command -v "$tool" >/dev/null || die "Missing on this machine: $tool"
    done
    if [ "${MWD_ISOLATED:-}" != 1 ]; then
        exec env MWD_ISOLATED=1 unshare --mount --propagation private \
            --pid --fork --kill-child --mount-proc --uts --ipc -- "$@"
    fi
}

in_root() { root=$1; shift; chroot "$root" /usr/bin/env DEBIAN_FRONTEND=noninteractive LC_ALL=C "$@"; }

# Unmount everything mounted beneath a directory, deepest first.
unmount_under() {
    findmnt -rno TARGET | grep "^$1/" | sort -r | while read -r m; do
        umount -l "$m"
    done
}

# Delete a build directory, but never while something is mounted in it and
# never across a filesystem boundary.
safe_rm() {
    [ -e "$1" ] || return 0
    unmount_under "$1"
    if findmnt -rno TARGET | grep -q "^$1/"; then
        die "Refusing to delete $1: something is still mounted inside it."
    fi
    rm -rf --one-file-system "$1"
}

# Private /proc, terminals, /run and the download cache for a system
# directory. Deliberately no host /dev and no /sys.
mount_system() {
    mkdir -p "$cache/apt-archives"
    mount -t proc proc "$1/proc"
    mount -t devpts -o newinstance,ptmxmode=0666,mode=0620,gid=5 devpts "$1/dev/pts"
    mount -t tmpfs tmpfs "$1/dev/shm"
    mount -t tmpfs tmpfs "$1/run"
    mount --bind "$cache/apt-archives" "$1/var/cache/apt/archives"
}

# write_sources <root> [types]   (types: "deb" or "deb deb-src")
write_sources() {
    if [ "$distro" = debian ]; then
        cat > "$1/etc/apt/sources.list.d/debian.sources" <<SOURCES
Types: ${2:-deb}
URIs: $mirror
Suites: $suite $suite-updates
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg

Types: ${2:-deb}
URIs: http://security.debian.org/debian-security/
Suites: $suite-security
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
SOURCES
        rm -f "$1/etc/apt/sources.list"
        return 0
    fi
    cat > "$1/etc/apt/sources.list.d/ubuntu.sources" <<SOURCES
Types: ${2:-deb}
URIs: $mirror
Suites: $suite $suite-updates $suite-backports
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg

Types: ${2:-deb}
URIs: http://security.ubuntu.com/ubuntu/
Suites: $suite-security
Components: main restricted universe multiverse
Signed-By: /usr/share/keyrings/ubuntu-archive-keyring.gpg
SOURCES
    rm -f "$1/etc/apt/sources.list"
}

# Do not start services while installing packages.
block_services() {
    printf '#!/bin/sh\nexit 101\n' > "$1/usr/sbin/policy-rc.d"
    chmod +x "$1/usr/sbin/policy-rc.d"
}

# The key that verifies the distribution's package archive. Hosts of the
# same family have it installed; elsewhere it is unpacked from the
# distribution's keyring package into the cache, without installing anything.
find_keyring() {
    if [ "$distro" = debian ]; then
        kpkg=debian-archive-keyring; kfile=debian-archive-keyring.gpg
    else
        kpkg=ubuntu-keyring; kfile=ubuntu-archive-keyring.gpg
    fi
    keyring=/usr/share/keyrings/$kfile
    [ -f "$keyring" ] && return 0
    keyring="$cache/keyring/$kfile"
    [ -f "$keyring" ] && return 0
    mkdir -p "$cache/keyring"
    tmp=$(mktemp -d)
    (cd "$tmp" && apt-get download "$kpkg" >/dev/null 2>&1 &&
        dpkg-deb --fsys-tarfile "$kpkg"_*.deb |
        tar -x "./usr/share/keyrings/$kfile") ||
        die "Cannot get the $distro archive key. Put $kfile in $cache/keyring/."
    cp "$tmp/usr/share/keyrings/$kfile" "$keyring"
    rm -rf "$tmp"
}

# A minimal Ubuntu (or Debian) system in a directory.
bootstrap() {
    mkdir -p "$cache/debootstrap"
    if [ "$distro" = debian ]; then
        # The "sid" script bootstraps any current Debian suite, also on hosts
        # whose debootstrap is older than the suite (no script for it yet).
        debootstrap --arch=amd64 --variant=minbase --keyring="$keyring" \
            --cache-dir="$cache/debootstrap" \
            --components=main,contrib,non-free,non-free-firmware \
            "$suite" "$1" "$mirror" /usr/share/debootstrap/scripts/sid
    else
        debootstrap --arch=amd64 --variant=minbase --keyring="$keyring" \
            --cache-dir="$cache/debootstrap" \
            --components=main,restricted,universe,multiverse \
            "$suite" "$1" "$mirror"
    fi
    write_sources "$1"
    block_services "$1"
    rm -f "$1/etc/resolv.conf"
    cp /etc/resolv.conf "$1/etc/resolv.conf"
}
