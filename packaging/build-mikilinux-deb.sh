#!/bin/sh
# Packages Mikilinux's own defaults as mikilinux-settings_<version>_all.deb
# in packaging/build/: the Arc-Dark theme, Papirus-Dark icons, the
# application menu (Menu Mikilinux), and Arc-Dark window title bars.
set -eu

here=$(cd "$(dirname "$0")/.." && pwd)
version=${1:-0.1}
root=$(mktemp -d)
trap 'rm -rf "$root"' EXIT

install -Dm644 "$here/mikilinux/zz_mikilinux.gschema.override" "$root/usr/share/glib-2.0/schemas/zz_mikilinux.gschema.override"
# The application menu: on the Super key (labwc/rc.xml) and as a button on
# the panel (mikilinux.layout, the panel new users start with).
install -Dm755 "$here/mikilinux/mikilinux-menu-app" "$root/usr/libexec/mikilinux/mikilinux-menu-app"
install -Dm755 "$here/mikilinux/mikilinux-menu" "$root/usr/bin/mikilinux-menu"
# The name a session started before this version still calls for Super.
ln -s mikilinux-menu "$root/usr/bin/mikilinux-launcher"
install -Dm644 "$here/mikilinux/mikilinux.layout" "$root/usr/share/mate-panel/layouts/mikilinux.layout"
install -Dm644 "$here/mikilinux/mikilinux-menu.desktop" "$root/usr/share/applications/mikilinux-menu.desktop"
install -Dm644 "$here/mikilinux/mikilinux-menu-autostart.desktop" "$root/etc/xdg/autostart/mikilinux-menu.desktop"
# Panel settings without dragging (dragging on the panel jumps on Wayland).
install -Dm755 "$here/mikilinux/mikilinux-pannello" "$root/usr/bin/mikilinux-pannello"
install -Dm644 "$here/mikilinux/mikilinux-pannello.desktop" "$root/usr/share/applications/mikilinux-pannello.desktop"
# "Spazio", the panel item that makes room between others: C, loaded by the
# panel. Built against the mate-panel that build-all.sh has just built (amd64
# only, like satty in mate-wayland-desktop).
mkdir -p "$root/usr/lib/mikilinux"
# shellcheck disable=SC2046
cc -O2 -Wall -Werror -shared -fPIC -o "$root/usr/lib/mikilinux/libmikilinux-spazio.so" \
    "$here/mikilinux/spazio/spazio.c" $(pkg-config --cflags --libs libmatepanelapplet-4.0)
strip --strip-unneeded "$root/usr/lib/mikilinux/libmikilinux-spazio.so"
install -Dm644 "$here/mikilinux/spazio/org.mikilinux.panel.Space.mate-panel-applet" "$root/usr/share/mate-panel/applets/org.mikilinux.panel.Space.mate-panel-applet"
install -Dm644 "$here/mikilinux/spazio/org.mikilinux.panel.space.gschema.xml" "$root/usr/share/glib-2.0/schemas/org.mikilinux.panel.space.gschema.xml"
# Power (idle lock, screens off, sleep) and touchpad/mouse settings.
install -Dm755 "$here/mikilinux/mikilinux-impostazioni" "$root/usr/bin/mikilinux-impostazioni"
install -Dm644 "$here/mikilinux/mikilinux-impostazioni.desktop" "$root/usr/share/applications/mikilinux-impostazioni.desktop"
# What closing the lid does: written to logind's settings as root, asked
# through polkit.
install -Dm755 "$here/mikilinux/mikilinux-lid" "$root/usr/libexec/mikilinux/mikilinux-lid"
install -Dm644 "$here/mikilinux/org.mikilinux.lid.policy" "$root/usr/share/polkit-1/actions/org.mikilinux.lid.policy"
# labwc reads themerc-override from its configuration folder, which for this
# session is /etc/xdg/mate-wayland-desktop (or the user's own copy).
# "Mikilinux" in Appearance: choosing Arc-Dark there also brings the icons
# and pointer that theme names (Adwaita, DMZ-Black); this brings ours.
install -Dm644 "$here/mikilinux/theme/index.theme" "$root/usr/share/themes/Mikilinux/index.theme"
install -Dm644 "$here/mikilinux/panel.css" "$root/usr/share/mikilinux/panel.css"
install -Dm755 "$here/mikilinux/mikilinux-gtk-css" "$root/usr/libexec/mikilinux/mikilinux-gtk-css"
install -Dm644 "$here/mikilinux/mikilinux-gtk-css.desktop" "$root/etc/xdg/autostart/mikilinux-gtk-css.desktop"
# Wallpapers: desktop and login screen (set in zz_mikilinux), lock screen.
install -Dm644 "$here/artwork/mikilinux/mikilinux-wallpaper-3840x2160.png" "$root/usr/share/backgrounds/mikilinux/mikilinux-wallpaper-3840x2160.png"
install -Dm644 "$here/artwork/mikilinux/mikilinux-lockscreen-3840x2160.png" "$root/usr/share/backgrounds/mikilinux/mikilinux-lockscreen-3840x2160.png"
install -Dm644 "$here/artwork/mikilinux/logo-mikilinux-mate.png" "$root/usr/share/pixmaps/mikilinux-logo.png"
# The lock screen's settings belong to mate-wayland-desktop; Mikilinux's own
# replace them through a dpkg diversion (see preinst), and are given back
# when mikilinux-settings is removed.
install -Dm644 "$here/mikilinux/gtklock-config.ini" "$root/etc/xdg/gtklock/config.ini"
install -Dm644 "$here/mikilinux/wdisplays-hidden.desktop" "$root/usr/share/applications/network.cycles.wdisplays.desktop"
install -Dm644 "$here/mikilinux/mate-screenshot.desktop" "$root/usr/share/applications/mate-screenshot.desktop"
install -Dm644 "$here/mikilinux/lightdm-mikilinux.conf" "$root/etc/lightdm/lightdm.conf.d/60-mikilinux.conf"
install -Dm644 "$here/mikilinux/themerc-override" "$root/etc/xdg/mate-wayland-desktop/themerc-override"

mkdir -p "$root/DEBIAN"
cat > "$root/DEBIAN/control" <<CONTROL
Package: mikilinux-settings
Version: $version
Architecture: all
Maintainer: Michele Ippoliti <micheleciondolo@users.noreply.github.com>
Depends: mate-wayland-desktop, mate-panel (>= 1.29.3), arc-theme, papirus-icon-theme, breeze-cursor-theme, python3-gi, gir1.2-gtk-3.0, gir1.2-gtklayershell-0.1, libglib2.0-bin, pkexec | policykit-1
Recommends: blueman, gparted, gnome-disk-utility, x11-xserver-utils, caja-open-terminal, network-manager-applet, pavucontrol, xdg-desktop-portal-wlr, xdg-desktop-portal-gtk, mate-indicator-applet, gvfs-backends, mate-system-monitor, power-profiles-daemon
Section: x11
Priority: optional
Description: Mikilinux defaults for the MATE Wayland session
 Arc-Dark theme, Papirus-Dark icons, "Menu Mikilinux", an application menu
 with search on the Super key, Arc-Dark window title bars and a black mouse
 pointer, "Pannello", a window to arrange the panel's items, and
 "Impostazioni Mikilinux" for power, touchpad and mouse.
CONTROL
cat > "$root/DEBIAN/preinst" <<'PREINST'
#!/bin/sh
set -e
if [ "$1" = install ] || [ "$1" = upgrade ]; then
    dpkg-divert --package mikilinux-settings --add --rename \
        --divert /etc/xdg/gtklock/config.ini.mate-wayland-desktop /etc/xdg/gtklock/config.ini
    dpkg-divert --package mikilinux-settings --add --rename \
        --divert /usr/share/applications/network.cycles.wdisplays.desktop.wdisplays \
        /usr/share/applications/network.cycles.wdisplays.desktop
    dpkg-divert --package mikilinux-settings --add --rename \
        --divert /usr/share/applications/mate-screenshot.desktop.mate-utils \
        /usr/share/applications/mate-screenshot.desktop
fi
PREINST
cat > "$root/DEBIAN/postinst" <<'POSTINST'
#!/bin/sh
set -e
if [ "$1" = configure ] && command -v glib-compile-schemas >/dev/null; then
    glib-compile-schemas /usr/share/glib-2.0/schemas
fi
# Versions 0.1+git24 and nearby hid the HiDPI launcher, which is gone now.
if [ "$1" = configure ] && [ "$(dpkg-divert --listpackage /usr/share/applications/hidpi-launcher.desktop)" = mikilinux-settings ]; then
    dpkg-divert --package mikilinux-settings --remove --rename \
        --divert /usr/share/applications/hidpi-launcher.desktop.mate-wayland-desktop \
        /usr/share/applications/hidpi-launcher.desktop
fi
POSTINST
cat > "$root/DEBIAN/postrm" <<'POSTRM'
#!/bin/sh
set -e
if command -v glib-compile-schemas >/dev/null && [ -d /usr/share/glib-2.0/schemas ]; then
    glib-compile-schemas /usr/share/glib-2.0/schemas
fi
if [ "$1" = remove ] || [ "$1" = purge ] || [ "$1" = abort-install ]; then
    dpkg-divert --package mikilinux-settings --remove --rename \
        --divert /etc/xdg/gtklock/config.ini.mate-wayland-desktop /etc/xdg/gtklock/config.ini
    dpkg-divert --package mikilinux-settings --remove --rename \
        --divert /usr/share/applications/network.cycles.wdisplays.desktop.wdisplays \
        /usr/share/applications/network.cycles.wdisplays.desktop
    dpkg-divert --package mikilinux-settings --remove --rename \
        --divert /usr/share/applications/mate-screenshot.desktop.mate-utils \
        /usr/share/applications/mate-screenshot.desktop
fi
POSTRM
chmod 755 "$root/DEBIAN/preinst" "$root/DEBIAN/postinst" "$root/DEBIAN/postrm"

mkdir -p "$here/packaging/build"
dpkg-deb --root-owner-group --build "$root" "$here/packaging/build/mikilinux-settings_${version}_all.deb"
