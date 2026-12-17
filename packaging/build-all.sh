#!/bin/sh
# Builds every package this project ships into packaging/build/:
# the MATE components listed in packaging/packages.conf, and our own
# mate-wayland-desktop package.
#
# Usage: sudo packaging/build-all.sh [--fresh]
#
# Works on any Linux host with debootstrap. The builds run inside an Ubuntu
# system kept in iso/cache/builder, isolated from the host (see
# lib/ubuntu-root.sh); nothing is installed on the host. --fresh recreates
# that build system first.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
top=$(dirname "$here")
if [ "${DISTRO:-ubuntu}" = debian ]; then
    suite=${SUITE:-forky}
    mirror=${MIRROR:-http://deb.debian.org/debian}
    # The same MATE versions as upstream's packages.conf, so a new MATE
    # release there (brought in by the weekly upstream sync) is built for
    # Debian too. Without labwc: Debian ships a newer one than the one
    # Ubuntu's build patches, and the session uses it.
    if [ -z "${PACKAGES_CONF:-}" ]; then
        packages_conf=$(mktemp)
        grep -v '^labwc[[:space:]]' "$here/packages.conf" > "$packages_conf"
    else
        packages_conf=$PACKAGES_CONF
    fi
else
    suite=${SUITE:-resolute}
    mirror=${MIRROR:-http://archive.ubuntu.com/ubuntu}
    packages_conf=${PACKAGES_CONF:-$here/packages.conf}
fi
cache="$top/iso/cache"
builder="$cache/builder"
. "$top/lib/ubuntu-root.sh"
isolate "$0" "$@"

fresh=0
for arg in "$@"; do
    case "$arg" in
        --fresh) fresh=1 ;;
        *) die "Unknown option: $arg" ;;
    esac
done

trap 'unmount_under "$builder"' EXIT
find_keyring

if [ "$fresh" -eq 1 ] || [ ! -f "$builder/.ready-$suite" ]; then
    safe_rm "$builder"
    mkdir -p "$builder"
    bootstrap "$builder"
    write_sources "$builder" "deb deb-src"
    mount_system "$builder"
    in_root "$builder" apt-get update
    in_root "$builder" apt-get -y install --no-install-recommends \
        build-essential dpkg-dev devscripts fakeroot curl ca-certificates patch
    unmount_under "$builder"
    touch "$builder/.ready-$suite"
fi

mount_system "$builder"
mkdir -p "$builder/src"
mount --bind "$top" "$builder/src"
in_root "$builder" apt-get update

mkdir -p "$here/build"
# With MWD_GIT_VERSIONS=1 (set by the GitHub Action) each package's version
# ends in +git<N>, N being the number of commits that touched that package's
# own files. A package nobody changed keeps its version, so apt on installed
# systems does not download it again after every build.
changes() {
    [ "${MWD_GIT_VERSIONS:-}" = 1 ] || return 0
    git -C "$top" -c safe.directory='*' rev-list --count HEAD -- "$@"
}
if [ "$fresh" -eq 1 ]; then
    find "$here/build" -mindepth 1 -maxdepth 1 ! -name '*.tar.xz' -exec rm -rf {} +
fi

# build/<name>.built records which version of a component was built and the
# .deb files it produced. A component is rebuilt only when its version, our
# revision, or anything in packaging/<name>/ has changed.
grep -v '^#' "$packages_conf" | grep -v '^$' | while read -r name version; do
    tag=0mwd
    [ -f "$here/$name/ubuntu-source" ] && tag=99mwd
    [ "$distro" = debian ] && tag=99mwd
    MWD_BUILD=$(changes "packaging/$name" packaging/build-package.sh packaging/revision)
    revision=$(cat "$here/revision")${MWD_BUILD:++git$MWD_BUILD}
    want="$name $version-$tag$revision $(cat "$here/$name"/adjust.sh "$here/$name"/patches/*.patch 2>/dev/null | sha256sum | cut -c1-16)"
    stamp="$here/build/$name.built"
    if [ "$(head -n 1 "$stamp" 2>/dev/null)" = "$want" ]; then
        echo "== $name $version is already built"
    else
        echo "== Building $name $version"
        # Remove what an earlier build of this component produced, so an
        # ISO never picks up packages from two versions.
        if [ -f "$stamp" ]; then
            sed 1d "$stamp" | while read -r f; do rm -f "$here/build/$f"; done
            rm -f "$stamp"
        fi
        in_root "$builder" env DISTRO="$distro" MWD_BUILD="${MWD_BUILD:-}" /src/packaging/build-package.sh "$name" "$version" </dev/null
        { echo "$want"
          sed -n '/^Files:/,$p' "$here/build/${name}_$version-$tag${revision}_amd64.changes" |
              awk '{print $5}' | grep '\.deb$'
        } > "$stamp"
    fi
    # Later components are built against this one.
    debs=$(sed 1d "$stamp" | sed 's|^|/src/packaging/build/|' | tr '\n' ' ')
    in_root "$builder" sh -c "apt-get -y install $debs" </dev/null
done

# The session package is everything in the repository except the MATE
# components above, Mikilinux's own files and the documentation.
n=$(changes . ':(exclude)packaging/*/' ':(exclude)packaging/build-package.sh' \
    ':(exclude)packaging/build-mikilinux-deb.sh' ':(exclude)mikilinux' \
    ':(exclude)artwork/mikilinux' ':(exclude).github' ':(exclude)*.md' \
    ':(exclude)iso-mikilinux')
in_root "$builder" /src/packaging/build-session-deb.sh "0.1${n:++git$n}" </dev/null
# Mikilinux's own defaults (theme, icons, launcher), Debian build only.
if [ "$distro" = debian ]; then
    n=$(changes mikilinux packaging/build-mikilinux-deb.sh artwork/mikilinux)
    in_root "$builder" /src/packaging/build-mikilinux-deb.sh "0.1${n:++git$n}" </dev/null
fi

# The results belong to the person who ran sudo, not to root.
if [ -n "${SUDO_UID:-}" ]; then
    chown -R "$SUDO_UID:${SUDO_GID:-$SUDO_UID}" "$here/build"
fi
ls "$here"/build/*.deb
