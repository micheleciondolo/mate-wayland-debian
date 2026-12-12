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
# Panel settings without dragging (dragging on the panel jumps on Wayland).
install -Dm755 "$here/mikilinux/mikilinux-pannello" "$root/usr/bin/mikilinux-pannello"
install -Dm644 "$here/mikilinux/mikilinux-pannello.desktop" "$root/usr/share/applications/mikilinux-pannello.desktop"
# Power (idle lock, screens off, sleep) and touchpad/mouse settings.
install -Dm755 "$here/mikilinux/mikilinux-impostazioni" "$root/usr/bin/mikilinux-impostazioni"
install -Dm644 "$here/mikilinux/mikilinux-impostazioni.desktop" "$root/usr/share/applications/mikilinux-impostazioni.desktop"
# What closing the lid does: written to logind's settings as root, asked
# through polkit.
install -Dm755 "$here/mikilinux/mikilinux-lid" "$root/usr/libexec/mikilinux/mikilinux-lid"
install -Dm644 "$here/mikilinux/org.mikilinux.lid.policy" "$root/usr/share/polkit-1/actions/org.mikilinux.lid.policy"
# labwc reads themerc-override from its configuration folder, which for this
# session is /etc/xdg/mate-wayland-desktop (or the user's own copy).
install -Dm644 "$here/mikilinux/panel.css" "$root/usr/share/mikilinux/panel.css"
install -Dm755 "$here/mikilinux/mikilinux-gtk-css" "$root/usr/libexec/mikilinux/mikilinux-gtk-css"
install -Dm644 "$here/mikilinux/mikilinux-gtk-css.desktop" "$root/etc/xdg/autostart/mikilinux-gtk-css.desktop"
install -Dm644 "$here/mikilinux/themerc-override" "$root/etc/xdg/mate-wayland-desktop/themerc-override"

mkdir -p "$root/DEBIAN"
cat > "$root/DEBIAN/control" <<CONTROL
Package: mikilinux-settings
Version: $version
Architecture: all
Maintainer: Michele Ippoliti <micheleciondolo@users.noreply.github.com>
Depends: mate-wayland-desktop, arc-theme, papirus-icon-theme, breeze-cursor-theme, fuzzel, python3-gi, gir1.2-gtk-3.0, pkexec | policykit-1
Recommends: blueman, network-manager-applet, pavucontrol, gammastep, xdg-desktop-portal-wlr, xdg-desktop-portal-gtk, mate-indicator-applet, gvfs-backends, mate-system-monitor, power-profiles-daemon
Section: x11
Priority: optional
Description: Mikilinux defaults for the MATE Wayland session
 Arc-Dark theme, Papirus-Dark icons, the fuzzel app launcher on the Super
 key in matching colours, Arc-Dark window title bars and a black mouse
 pointer, "Pannello", a window to arrange the panel's items, and
 "Impostazioni Mikilinux" for power, touchpad and mouse.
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
