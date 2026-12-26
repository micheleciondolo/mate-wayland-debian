#!/usr/bin/python3
"""Boots the ISO in a virtual machine (QEMU/KVM) and takes screenshots of the
live session: the desktop, Menu Mikilinux, and the installer started from it.
Usage: boot-test.py <iso> <out dir> [--uefi]
The pictures are put together in one JPEG, <out dir>/boot.jpg."""
import os
import socket
import subprocess
import sys
import time

from PIL import Image

iso, out = sys.argv[1:3]
os.makedirs(out, exist_ok=True)
sock = os.path.join(out, "monitor")
command = ["qemu-system-x86_64", "-enable-kvm", "-cpu", "host", "-smp", "4", "-m", "6144",
           "-cdrom", iso, "-boot", "d", "-vga", "none", "-device", "virtio-vga,xres=1280,yres=800",
           "-display", "none", "-device", "virtio-tablet-pci", "-nic", "user",
           "-monitor", "unix:%s,server,nowait" % sock]
if "--uefi" in sys.argv:
    command += ["-bios", "/usr/share/ovmf/OVMF.fd"]
# An empty disk, so that the installer has something to install on.
disk = os.path.join(out, "disk.img")
with open(disk, "wb") as f:
    f.truncate(30 * 1024 ** 3)
command += ["-drive", "file=%s,format=raw,if=virtio" % disk]
vm = subprocess.Popen(command)
time.sleep(3)
monitor = socket.socket(socket.AF_UNIX)
monitor.connect(sock)
shots = []


def say(line):
    monitor.sendall((line + "\n").encode())
    time.sleep(0.15)


def shot(name):
    path = os.path.abspath(os.path.join(out, name + ".ppm"))
    say("screendump " + path)
    time.sleep(1.5)
    shots.append(path)
    print(name, flush=True)


def write(text):
    for letter in text:
        say("sendkey " + letter)


time.sleep(5 if "--uefi" in sys.argv else 1)  # UEFI firmware is slower
shot("1-boot")
time.sleep(115)  # the boot menu starts by itself
shot("2-desktop")
say("sendkey meta_l")
time.sleep(5)
shot("3-menu")
write("installa")
time.sleep(2)
shot("4-search")
say("sendkey ret")
time.sleep(25)
shot("5-installer")
# The Appearance window: its theme has to be "Mikilinux", not "Custom".
say("sendkey meta_l")
time.sleep(4)
write("aspetto")
time.sleep(2)
say("sendkey ret")
time.sleep(12)
shot("6-appearance")
say("quit")
vm.wait(20)

pictures = [Image.open(p).convert("RGB") for p in shots if os.path.exists(p)]
width, height = 640, 400
sheet = Image.new("RGB", (width * 2, height * ((len(pictures) + 1) // 2)))
for number, picture in enumerate(pictures):
    sheet.paste(picture.resize((width, height)), ((number % 2) * width, (number // 2) * height))
sheet.save(os.path.join(out, "boot.jpg"), quality=72)
