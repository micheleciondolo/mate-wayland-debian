# Run inside the session by test-session-inside.sh: uses the desktop, and
# leaves screenshots and lists in /tmp/t for test-session-check.py.
T=/tmp/t
at() { wlrctl pointer move -5000 -5000; wlrctl pointer move "$1" "$2"; sleep 0.6; }
click() { at "$1" "$2"; wlrctl pointer click left; }
pids() {
    for p in mate-panel caja mate-settings-daemon mikilinux-menu-app; do
        echo "$p $(ps -eo pid=,stat=,args= | grep -v -e grep -e 'sh -c' | awk -v p="$p" \
            '$2 !~ /Z/ && index($3 " " $4, p) {print $1; exit}')"
    done
}
sleep 35
pids > $T/pids1; grim $T/1-desktop.png
wtype -k Super_L; sleep 2; grim $T/2-menu.png
click 900 500; sleep 2; grim $T/3-closed.png
click 10 10; sleep 2; grim $T/4-panel-button.png
click 900 500; sleep 1
caja --no-desktop /usr & mate-terminal & mate-appearance-properties & mate-control-center &
sleep 12; wlrctl toplevel list > $T/windows; grim $T/5-windows.png
pids > $T/pids2
for k in org.mate.interface:gtk-theme org.mate.Marco.general:theme org.mate.interface:icon-theme \
    org.mate.peripherals-mouse:cursor-theme org.mate.peripherals-mouse:cursor-size; do
    gsettings get "${k%:*}" "${k#*:}"
done | tr -d "'" | tr '\n' ' ' > $T/theme
for w in caja mate-terminal mate-appearance-properties mate-control-center; do wlrctl toplevel close "app_id:$w"; done
mikilinux-impostazioni & mikilinux-pannello &
sleep 6; wlrctl toplevel list > $T/windows2; grim $T/6-mikilinux.png
wlrctl toplevel close "title:Mikilinux Settings"; wlrctl toplevel close "title:Panel – Mikilinux"; sleep 1
# Screenshots: the menu's entry lets an area be chosen; satty opens.
gtk-launch mate-screenshot & sleep 3
pgrep -x slurp > $T/slurp; wtype -k Escape; sleep 1
mate-wayland-desktop-screenshot screen & sleep 10
wlrctl toplevel list > $T/windows3; grim $T/6b-satty.png
pkill -x satty; sleep 1
# The menu's button moved to the right end of the panel at the bottom: the
# menu has to follow it there.
for o in $(gsettings get org.mate.panel object-id-list | tr -d "[],'"); do
    s=org.mate.panel.object:/org/mate/panel/objects/$o/
    gsettings get $s launcher-location | grep -q mikilinux-menu || continue
    gsettings set $s toplevel-id bottom; gsettings set $s pack-type end; gsettings set $s pack-index 1
done
sleep 1; mate-panel --replace >/dev/null 2>&1 &
sleep 8; grim $T/7-moved.png
wtype -k Super_L; sleep 2; grim $T/8-menu-moved.png
labwc --exit
