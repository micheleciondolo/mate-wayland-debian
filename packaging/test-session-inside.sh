#!/bin/sh
# The part of test-session.sh that runs inside the clean Debian system.
set -eu
url=$1 suite=$2
export DEBIAN_FRONTEND=noninteractive
echo "deb [trusted=yes] $url $suite main" > /etc/apt/sources.list.d/m.list
printf 'Package: *\nPin: release o=mate-wayland-debian\nPin-Priority: 1001\n' > /etc/apt/preferences.d/m
{
    apt-get install -y ca-certificates || { sed -i '/^deb/s/^/#/' /etc/apt/sources.list.d/m.list
        apt-get update; apt-get install -y ca-certificates
        sed -i 's/^#deb/deb/' /etc/apt/sources.list.d/m.list; }
    apt-get update
    apt-get install -y mikilinux-settings mate-panel caja mate-settings-daemon \
        mate-control-center mate-terminal mate-applets mate-media marco \
        mate-utils libgtk-3-bin pipewire-pulse pulseaudio-utils \
        wtype wlrctl grim wlr-randr python3-pil procps
} > /tmp/apt.log 2>&1 || { tail -30 /tmp/apt.log; exit 1; }
dpkg-query -W mikilinux-settings mate-wayland-desktop mate-desktop-common mate-panel caja \
    mate-settings-daemon mate-control-center labwc

echo "mate-utils' own screenshot entry: $(dpkg -L mate-utils | grep 'applications/.*screenshot' | xargs -r dpkg-divert --truename)"

useradd -m tester
install -d -o tester -m 700 /tmp/run
install -d -o tester /tmp/t
cp -r /etc/xdg/mate-wayland-desktop /tmp/t/cfg
printf '\nsh /t/test-session-steps.sh >/tmp/t/steps.log 2>&1 &\n' >> /tmp/t/cfg/autostart
chown -R tester /tmp/t
su tester -s /bin/sh -c 'cd; env -i PATH=/usr/local/bin:/usr/bin:/bin:/usr/games HOME=$HOME USER=tester \
    XDG_RUNTIME_DIR=/tmp/run XDG_CURRENT_DESKTOP=MATE XDG_MENU_PREFIX=mate- XDG_SESSION_TYPE=wayland \
    LANG=C.UTF-8 WLR_BACKENDS=headless WLR_RENDERER=pixman WLR_LIBINPUT_NO_DEVICES=1 \
    MATE_WAYLAND_DESKTOP_NESTED=1 timeout 360 dbus-run-session labwc -C /tmp/t/cfg' > /tmp/t/labwc.log 2>&1 || true
cat /tmp/t/steps.log
python3 /t/test-session-check.py /tmp/t /out && exit 0
echo "== labwc"; tail -15 /tmp/t/labwc.log
for f in caja mate-panel mate-settings-daemon; do
    echo "== $f"; tail -15 "/home/tester/.local/state/mate-wayland-desktop/$f.log" || true
done
exit 1
