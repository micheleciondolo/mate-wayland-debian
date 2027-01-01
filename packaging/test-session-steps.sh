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
pgrep -x slurp > $T/slurp; wtype -s 500 -k Escape; sleep 1
pkill -x slurp  # a simulated key can come too early for a new window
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
# A "Spazio" of 300 pixels before the window list, on the panel at the bottom.
O=org.mate.panel.object:/org/mate/panel/objects
gsettings set $O/window-list/ pack-index 2
gsettings set $O/spazio/ object-type applet; gsettings set $O/spazio/ toplevel-id bottom
gsettings set $O/spazio/ applet-iid MikilinuxSpaceFactory::MikilinuxSpace
gsettings set $O/spazio/ pack-type start; gsettings set $O/spazio/ pack-index 1
gsettings get org.mate.SettingsDaemon.plugins.clipboard active > $T/clipboard
W=org.mikilinux.panel.space:/org/mate/panel/objects/spazio/prefs/
gsettings set $W width 300
gsettings set org.mate.panel object-id-list "$(gsettings get org.mate.panel object-id-list | sed "s/]$/, 'spazio']/")"
# Sound without a sound card, so that the restarted panel has a volume icon.
pipewire & sleep 1; wireplumber & pipewire-pulse & sleep 2
pactl load-module module-null-sink media.class=Audio/Sink sink_name=prova
pactl set-default-sink prova
sleep 1; mate-panel --replace >/dev/null 2>&1 &
sleep 8; grim $T/7-moved.png
gsettings set $W width 10; sleep 1; grim $T/s1.png; gsettings set $W width 300; sleep 1
wtype -k Super_L; sleep 2; grim $T/8-menu-moved.png
wtype -k Super_L; sleep 1
# The volume icon is where scrolling changes the volume. Its slider opens
# with a click and closes with one elsewhere, or on the icon.
vol() { pactl get-sink-volume prova | grep -o '[0-9]*%' | head -1; }
pactl set-sink-volume prova 50%; sleep 1
start=$(vol); x=1275; found=
while [ $x -gt 700 ] && [ -z "$found" ]; do
    wlrctl pointer move -5000 -5000; wlrctl pointer move $x 10; wlrctl pointer scroll 15 0
    sleep 0.3; [ "$(vol)" = "$start" ] || found=$x
    x=$((x - 10))
done
echo "$start $(vol) ${found:-0}" > $T/volume
if [ -n "$found" ]; then
    sleep 4; at 640 600; grim $T/v0.png
    click $found 10; sleep 1.5; grim $T/v1.png
    click 640 600; sleep 1.5; grim $T/v2.png
    click $found 10; sleep 1.5; grim $T/v3.png
    click $found 10; sleep 1.5; at 640 600; grim $T/v4.png
fi
labwc --exit
