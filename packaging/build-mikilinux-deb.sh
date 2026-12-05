#!/bin/sh
# Packages Mikilinux's own defaults as mikilinux-settings_<version>_all.deb
# in packaging/build/: the Arc-Dark theme, Papirus-Dark icons, the app
# launcher (fuzzel) in matching colours, and Arc-Dark window title bars.
# Kept apart from mate-wayland-desktop, so upstream's files stay as they are.
set -eu

here=$(cd "$(dirname "$0")/.." && pwd)
version=${1:-0.1}
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT

install -Dm644 "$here/mikilinux/zz_mikilinux.gschema.override" "$root/usr/share/glib-2.0/schemas/zz_mikilinux.gschema.override"
# Debian's fuzzel package owns /etc/xdg/fuzzel/fuzzel.ini, so Mikilinux's
# colours live here and mikilinux-launcher passes them to fuzzel.
install -Dm644 "$here/mikilinux/fuzzel.ini" "$root/usr/share/mikilinux/fuzzel.ini"
install -Dm755 "$here/mikilinux/mikilinux-launcher" "$root/usr/bin/mikilinux-launcher"
# Dark panels: per-user panel settings, so set at login by a small script.
install -Dm755 "$here/mikilinux/mikilinux-panel-colours" "$root/usr/bin/mikilinux-panel-colours"
install -Dm644 "$here/mikilinux/mikilinux-panel-colours.desktop" "$root/etc/xdg/autostart/mikilinux-panel-colours.desktop"
# labwc reads themerc-override from its configuration folder, which for this
# session is /etc/xdg/mate-wayland-desktop (or the user's own copy).
install -Dm644 "$here/mikilinux/themerc-override" "$root/etc/xdg/mate-wayland-desktop/themerc-override"

mkdir -p "$root/DEBIAN"
cat > "$root/DEBIAN/control" <<CONTROL
Package: mikilinux-settings
Version: $version
Architecture: all
Maintainer: Michele Ippoliti <micheleciondolo@users.noreply.github.com>
Depends: mate-wayland-desktop, arc-theme, papirus-icon-theme, dmz-cursor-theme, fuzzel
Section: x11
Priority: optional
Description: Mikilinux defaults for the MATE Wayland session
 Arc-Dark theme, Papirus-Dark icons, the fuzzel app launcher on the Super
 key in matching colours, Arc-Dark window title bars and panels, and a
 black mouse pointer.
CONTROL
cat > "$root/DEBIAN/postinst" <<'POSTINST'
#!/bin/sh
set -e
if [ "$1" = configure ] && command -v glib-compile-schemas >/dev/null; then
    glib-compile-schemas /usr/share/glib-2.0/schemas
fi
POSTINST
cat > "$root/DEBIAN/postrm" <<'POSTRM'
#!/bin/sh
set -e
if command -v glib-compile-schemas >/dev/null && [ -d /usr/share/glib-2.0/schemas ]; then
    glib-compile-schemas /usr/share/glib-2.0/schemas
fi
POSTRM
chmod 755 "$root/DEBIAN/postinst" "$root/DEBIAN/postrm"

mkdir -p "$here/packaging/build"
dpkg-deb --root-owner-group --build "$root" "$here/packaging/build/mikilinux-settings_${version}_all.deb"
