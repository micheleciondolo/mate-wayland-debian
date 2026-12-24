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


def changed(a, b):
    """How much of the menu's area (top left) differs, from 0 to 1."""
    box = (0, 40, 520, 500)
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
check(opened > 0.3, "the menu opens with Super")
check(closed < 0.05, "the menu closes")
check(again > 0.3, "the menu opens from the panel")
windows = read("windows").lower()
print(windows)
for name in "caja", "terminal", "appearance", "control-center":
    check(name in windows, "window opens: " + name)

files = sorted(glob.glob(os.path.join(work, "*.png")))
sheet = Image.new("RGB", (1280, 360 * ((len(files) + 1) // 2)))
for i, f in enumerate(files):
    sheet.paste(Image.open(f).convert("RGB").resize((640, 360)), (i % 2 * 640, i // 2 * 360))
sheet.save(os.path.join(out, "session.jpg"), quality=75)
sys.exit(1 if bad else 0)
