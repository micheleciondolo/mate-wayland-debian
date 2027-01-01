#!/usr/bin/python3
"""Judges what test-session-steps.sh left behind. Exit code 0: all is well."""
import glob
import os
import sys

from PIL import Image, ImageChops

work, out = sys.argv[1:3]
bad = []


def check(ok, text):
    print(("ok      " if ok else "FAILED  ") + text)
    if not ok:
        bad.append(text)


def read(name):
    try:
        with open(os.path.join(work, name)) as f:
            return f.read()
    except OSError:
        return ""


def picture(name):
    try:
        return Image.open(os.path.join(work, name)).convert("RGB")
    except OSError:
        return Image.new("RGB", (1280, 720))


def changed(a, b, box=(0, 40, 520, 500)):
    """How much of the menu's area (top left) differs, from 0 to 1."""
    diff = ImageChops.difference(picture(a).crop(box), picture(b).crop(box)).convert("L")
    return sum(diff.point(lambda v: 255 if v > 12 else 0).histogram()[128:]) / (520 * 460)


before = dict((line.split() + [""])[:2] for line in read("pids1").splitlines())
after = dict((line.split() + [""])[:2] for line in read("pids2").splitlines())
for name in "mate-panel", "caja", "mate-settings-daemon", "mikilinux-menu-app":
    pid = before.get(name)
    check(bool(pid), name + " is running")
    check(bool(pid) and after.get(name) == pid, name + " did not crash")
strip = picture("1-desktop.png").crop((0, 0, 1280, 20)).convert("L")
check(len(strip.getcolors(65536)) > 20, "the panel draws its contents")
opened = changed("1-desktop.png", "2-menu.png")
closed = changed("1-desktop.png", "3-closed.png")
again = changed("3-closed.png", "4-panel-button.png")
print("menu: %.2f open, %.2f closed, %.2f from the panel" % (opened, closed, again))
check(opened > 0.1, "the menu opens with Super")
check(closed < 0.05, "the menu closes")
check(again > 0.1, "the menu opens from the panel")
# What the Appearance window compares with the theme "Mikilinux".
theme = read("theme").strip()
print("theme:", theme)
check(theme == "Arc-Dark Arc-Dark Papirus-Dark breeze_cursors 24", "the theme is Mikilinux")
windows = read("windows").lower()
print(windows)
for name in "caja", "terminal", "appearance", "control-center":
    check(name in windows, "window opens: " + name)
windows = read("windows2").lower()
for name in "mikilinux settings", "panel – mikilinux":
    check(name in windows, "window opens: " + name)
check(bool(read("slurp").strip()), "the menu's screenshot entry asks for an area")
check("satty" in read("windows3").lower(), "satty opens with the screenshot")
volume = (read("volume").split() + ["", "", "0"])[:3]
print("volume: %s, after scrolling %s, icon at %s" % tuple(volume))
x = int(volume[2])
check(x > 0, "scrolling over the volume icon changes the volume")
if x:
    around = (max(0, x - 200), 26, min(1280, x + 200), 300)
    seen = [changed("v0.png", "v%d.png" % n, around) for n in (1, 2, 3, 4)]
    print("volume slider: %.3f %.3f %.3f %.3f" % tuple(seen))
    check(seen[0] > 0.0015, "the volume slider opens")
    check(seen[1] < 0.0005, "a click elsewhere closes it")
    check(seen[2] > 0.0015, "it opens again")
    check(seen[3] < 0.0005, "a click on the icon closes it")
def busy(name):
    """How many colours the bottom panel has where the space should be."""
    return len(picture(name).crop((60, 700, 320, 716)).getcolors(65536))


print("space: %d colours, %d when narrow" % (busy("7-moved.png"), busy("s1.png")))
check(busy("7-moved.png") <= 4, "the space makes room before the window list")
check(busy("s1.png") > 4, "it follows its width at once")
check(read("clipboard").strip() == "false", "MATE's clipboard manager is off")
moved = changed("7-moved.png", "8-menu-moved.png", (760, 200, 1280, 660))
print("menu: %.2f at the bottom right" % moved)
check(moved > 0.1, "the menu follows its button")

files = sorted(glob.glob(os.path.join(work, "*.png")))
sheet = Image.new("RGB", (1280, 360 * ((len(files) + 1) // 2)))
for i, f in enumerate(files):
    sheet.paste(Image.open(f).convert("RGB").resize((640, 360)), (i % 2 * 640, i // 2 * 360))
sheet.save(os.path.join(out, "session.jpg"), quality=75)
sys.exit(1 if bad else 0)
