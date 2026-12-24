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
labwc --exit
