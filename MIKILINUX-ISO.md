# Mikilinux MATE ISO: decisions so far

Built by `iso-mikilinux/build.sh` (workflow "Mikilinux ISO", started by
hand). This records what the ISO contains, taken from the
`apt-mark showmanual` list of Michele's installed system (December 2026).

## How it would be built

- `live-build` on GitHub Actions, Debian **forky** from `deb.debian.org`.
- This repository added to the image's APT sources (key + pin), so the
  installed system keeps updating from Debian and from here.
- Installer: Calamares with Mikilinux branding.
- Published as a GitHub Release (`.iso`).

## Browser

- **LibreWolf** is the default browser (from its own repository, enabled
  with `extrepo enable librewolf`).
- **No Firefox**: `firefox-esr` is left out (task packages only recommend
  it, so it is not pulled in when recommends of the tasks are skipped).
- Default set for `x-www-browser` and the `text/html`, `http`, `https`
  handlers (to be done in mikilinux-settings).

## Packages

Base system: whatever Debian's installer needs; not listed.

Languages: Italian and English only.

    task-italian-desktop aspell-it iitalian witalian iamerican ibritish

Firmware: all, as on Debian's own images.

    amd64-microcode intel-microcode firmware-linux firmware-linux-free
    firmware-misc-nonfree firmware-amd-graphics firmware-intel-graphics
    firmware-nvidia-graphics firmware-intel-misc firmware-intel-sound
    firmware-sof-signed firmware-iwlwifi firmware-realtek firmware-atheros
    firmware-brcm80211 firmware-mediatek firmware-libertas bluez-firmware
    wireless-regdb (and the rest of firmware-* from the list)

Desktop and Mikilinux:

    task-mate-desktop mate-wayland-desktop mikilinux-settings
    blueman network-manager-applet pavucontrol gammastep
    power-profiles-daemon breeze-cursor-theme
    xdg-desktop-portal-gtk xdg-desktop-portal-wlr
    caja-open-terminal mate-dock-applet
    gparted gnome-disk-utility x11-xserver-utils plymouth

(Most of these should become dependencies of mikilinux-settings, so a
plain installation gets them too and this list gets shorter.)

Tools and applications:

    curl wget nano inxi tree iw flatpak extrepo
    vlc thunderbird thunderbird-l10n-it transmission librewolf

## Left out

- The 72 other `task-<language>-desktop` and their dictionaries.
- Personal applications: kdenlive, filezilla, telegram-desktop,
  vivaldi-stable, luzzoshare, spice-vdagent, indi-dsi.
- gnome-terminal (MATE Terminal is the terminal).
