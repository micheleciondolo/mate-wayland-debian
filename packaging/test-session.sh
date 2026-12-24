#!/bin/sh
# Starts the whole Mikilinux session, without a screen, on a clean Debian
# system with the packages of an APT repository, and checks that the desktop
# works: panel, file manager, settings daemon and menu are there and stay
# there, the menu opens and closes, MATE's own windows open. Fails otherwise.
#
# Usage: packaging/test-session.sh <repository directory or URL> <out dir>
# Needs docker. The screenshots are put together in <out dir>/session.jpg.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
mkdir -p "$2"
out=$(cd "$2" && pwd)
case "$1" in
    http*) set -- "$1" ;;
    *) set -- file:/repo -v "$(cd "$1" && pwd):/repo:ro" ;;
esac
url=$1; shift
exec docker run --rm --init "$@" -v "$here:/t:ro" -v "$out:/out" \
    "debian:${SUITE:-forky}" sh /t/test-session-inside.sh "$url" "${SUITE:-forky}"
