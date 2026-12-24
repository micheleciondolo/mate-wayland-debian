#!/bin/sh
# Builds one newer upstream MATE release as Ubuntu (or Debian) packages,
# reusing the distribution's own packaging for that component.
#
# Runs inside the Ubuntu build system that packaging/build-all.sh sets up;
# do not run it on the host.
#
# Usage: build-package.sh <name> <version>
#   e.g. build-package.sh mate-panel 1.29.2
# Output: .deb files in packaging/build/
set -eu

name=$1
version=$2
here=$(cd "$(dirname "$0")" && pwd)
build="$here/build"
revision=$(cat "$here/revision")${MWD_BUILD:++git$MWD_BUILD}
tarball="$name-$version.tar.xz"
url="https://github.com/mate-desktop/$name/releases/download/v$version/$tarball"

# uupdate stops for a keypress unless it knows who the packager is.
export DEBEMAIL=build@mate-wayland-desktop.invalid
export DEBFULLNAME="mate-wayland-desktop build"

mkdir -p "$build"
cd "$build"
rm -rf "$name"-*/

apt-get build-dep -y "$name"

apt-get source "$name"
if [ -f "$here/$name/ubuntu-source" ]; then
    # Ubuntu's source as it is (its version must be the one in
    # packages.conf); only our patches are added.
    keep_ubuntu_source=1
    [ -d "$name-$version" ] || { echo "Ubuntu's $name is not version $version" >&2; exit 1; }
elif [ "${DISTRO:-ubuntu}" = debian ] && [ -d "$name-$version" ]; then
    # Debian already packages this upstream version (e.g. mate-terminal
    # 1.28.3 in forky): rebuild Debian's source as it is, with its patches,
    # and add ours.
    keep_ubuntu_source=1
    echo "Debian's $name is already $version; rebuilding it with our changes."
else
    # Ubuntu's packaging, then swap in the newer upstream source.
    keep_ubuntu_source=0
    [ -f "$tarball" ] || curl -fL -o "$tarball" "$url"
    old=$(ls -d "$name"-*/ | head -1)
    (cd "$old" && uupdate --no-symlink -v "$version" "../$tarball" </dev/null)
fi
cd "$name-$version"

# Our builds carry our own version suffix, so they are never mistaken for
# Ubuntu's packages: <upstream>-0mwd<revision>. That sorts below Ubuntu's
# own revisions of the same upstream version, which is right for a newer
# upstream release but would let apt put Ubuntu's package back over a
# rebuild of the same version; those get -99mwd<revision>.
tag=0mwd
[ "$keep_ubuntu_source" -eq 1 ] && tag=99mwd
# On Debian the same upstream version may already be in the archive (for
# example mate-applets 1.28.1-1), and Debian's own revision would sort above
# ours: always use the high suffix so apt keeps our Wayland builds.
[ "${DISTRO:-ubuntu}" = debian ] && tag=99mwd
sed -i "1s/($version-[^)]*)/($version-$tag$revision)/" debian/changelog
head -1 debian/changelog | grep -q "($version-$tag$revision)"

# Ubuntu's patches were written for the old version. (With Ubuntu's own
# source they are already applied and stay.)
[ "$keep_ubuntu_source" -eq 1 ] || rm -rf debian/patches

# Newer releases add files and library symbols the old packaging does not
# list; do not fail the build over them.
sed -i 's/dh_missing --fail-missing/dh_missing --list-missing/' debian/rules
grep -q dh_missing debian/rules || printf '\noverride_dh_missing:\n\tdh_missing --list-missing\n' >> debian/rules
rm -f debian/*.symbols

# Per-component build options and file lists.
if [ -f "$here/$name/adjust.sh" ]; then
    . "$here/$name/adjust.sh"
fi

# Our code patches (to be offered upstream).
for p in "$here/$name"/patches/*.patch; do
    [ -f "$p" ] || continue
    echo "Applying $(basename "$p")"
    patch -p1 < "$p"
done

# The complete source these packages are built from (upstream code, Debian
# packaging, our changes), published next to them: the GPL asks for it.
srcname="${name}_$version-$tag$revision.source.tar.xz"
(cd .. && tar --exclude-vcs -cJf "$build/$srcname" "$name-$version")

DEB_BUILD_OPTIONS=nocheck dpkg-buildpackage -b -uc -us
echo "Packages are in $build"
